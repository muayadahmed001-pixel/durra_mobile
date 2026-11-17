import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../constants/app_constants.dart';
import '../../data/models/notification_model.dart';
import 'notification_service.dart';

class RealtimeService {
  RealtimeService._();
  static final RealtimeService instance = RealtimeService._();

  io.Socket? _socket;
  String? _currentUserId;
  String? _currentUserRole;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  final _notificationStreamController =
      StreamController<NotificationModel>.broadcast();
  Stream<NotificationModel> get notificationStream =>
      _notificationStreamController.stream;

  final _orderUpdateStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get orderUpdateStream =>
      _orderUpdateStreamController.stream;

  final _driverLocationStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get driverLocationStream =>
      _driverLocationStreamController.stream;

  void connect({
    required String userId,
    required String role,
    String? serverUrl,
  }) {
    _currentUserId = userId;
    _currentUserRole = role;

    final targetUrl = serverUrl ?? AppConstants.socketServerUrl;

    if (_socket != null && _socket!.connected) {
      _joinRooms();
      return;
    }

    try {
      _socket = io.io(
        targetUrl,
        io.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .enableAutoConnect()
            .enableReconnection()
            .setReconnectionDelay(2000)
            .setReconnectionAttempts(10)
            .setPath('/socket.io')
            .build(),
      );

      _socket!.onConnect((_) {
        _isConnected = true;
        debugPrint('[RealtimeService] Connected to WebSocket at $targetUrl');
        _joinRooms();
      });

      _socket!.onDisconnect((_) {
        _isConnected = false;
        debugPrint('[RealtimeService] Disconnected from WebSocket');
      });

      _socket!.onConnectError((err) {
        _isConnected = false;
        debugPrint('[RealtimeService] Connection error: $err');
      });

      _socket!.on('notification', (data) {
        debugPrint('[RealtimeService] Received notification event: $data');
        if (data is Map) {
          final payload = Map<String, dynamic>.from(data);
          final title = payload['title']?.toString() ?? 'إشعار جديد';
          final message = payload['message']?.toString() ?? '';
          final orderId = payload['orderId']?.toString();

          final notification = NotificationModel(
            id: payload['id']?.toString() ??
                'realtime_${DateTime.now().millisecondsSinceEpoch}',
            userId: _currentUserId ?? '',
            type: payload['type']?.toString() ?? 'GENERAL',
            title: title,
            message: message,
            orderId: orderId,
            data: payload,
            isRead: false,
            createdAt: DateTime.now(),
          );

          _notificationStreamController.add(notification);

          // Trigger System Local Notification (Banner & Sound)
          NotificationService.instance.showNotification(
            title: title,
            body: message,
            payload: orderId,
          );
        }
      });

      _socket!.on('order_updated', (data) {
        debugPrint('[RealtimeService] Received order_updated event: $data');
        if (data is Map) {
          _orderUpdateStreamController.add(Map<String, dynamic>.from(data));
        }
      });

      _socket!.on('driver_location_updated', (data) {
        if (data is Map) {
          _driverLocationStreamController.add(Map<String, dynamic>.from(data));
        }
      });
    } catch (e) {
      debugPrint('[RealtimeService] Exception during socket setup: $e');
    }
  }

  void _joinRooms() {
    if (_socket == null || !_socket!.connected) return;
    final joinData = {
      'userId': _currentUserId,
      'role': _currentUserRole,
    };
    _socket!.emit('join', joinData);
    debugPrint('[RealtimeService] Emitted join with $joinData');
  }

  void joinOrderRoom(String orderId) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit('join_order', orderId);
    }
  }

  void updateDriverLocation({
    required String driverId,
    required double latitude,
    required double longitude,
    String? orderId,
  }) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit('driver_location_updated', {
        'driverId': driverId,
        'latitude': latitude,
        'longitude': longitude,
        'orderId': orderId,
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
    _currentUserId = null;
    _currentUserRole = null;
  }
}
