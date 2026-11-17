import 'package:flutter_test/flutter_test.dart';
import 'package:durra_mobile/core/constants/app_constants.dart';
import 'package:durra_mobile/core/constants/abhar_districts.dart';
import 'package:durra_mobile/data/models/coupon_model.dart';
import 'package:durra_mobile/data/models/order_model.dart';
import 'package:durra_mobile/data/models/product_model.dart';
import 'package:durra_mobile/data/models/settings_model.dart';
import 'package:durra_mobile/data/models/user_model.dart';
import 'package:durra_mobile/logic/cart/cart_cubit.dart';
import 'package:durra_mobile/logic/admin/admin_state.dart';
import 'package:durra_mobile/logic/driver/driver_state.dart';
import 'package:durra_mobile/logic/orders/orders_state.dart';

void main() {
  group('Durra Mobile Smoke & Unit Tests', () {
    test('ProductModel parses JSON correctly', () {
      final json = {
        'id': 'prod-1',
        'name': 'خبز صامولي طازج',
        'price': 4.5,
        'image': 'https://example.com/bread.jpg',
        'categoryId': 'cat-bakery',
        'isFeatured': true,
        'isOnSale': false,
      };

      final product = ProductModel.fromJson(json);
      expect(product.id, 'prod-1');
      expect(product.name, 'خبز صامولي طازج');
      expect(product.price, 4.5);
      expect(product.isFeatured, true);
    });

    test('CartCubit adds item and calculates total correctly', () {
      final cubit = CartCubit();
      const product = ProductModel(
        id: 'prod-1',
        name: 'حليب نادك طازج',
        price: 9.0,
        image: '',
        categoryId: 'cat-dairy',
      );

      cubit.addItem(product, quantity: 2);
      expect(cubit.state.items.length, 1);
      expect(cubit.state.totalCount, 2);
      expect(cubit.state.subtotal, 18.0);
    });

    test('Abhar Districts list contains 11 designated zones', () {
      expect(AbharDistricts.list.length, 11);
      expect(AbharDistricts.list.first.id, 'yaqoot');
    });

    test('CouponModel calculates percentage and capped discounts accurately', () {
      const couponPercent = CouponModel(
        code: 'SAVE20',
        discountType: 'PERCENTAGE',
        discountValue: 20.0,
        minOrderAmount: 50.0,
        maxDiscount: 30.0,
      );

      expect(couponPercent.calculateDiscount(40.0), 0.0);
      expect(couponPercent.calculateDiscount(100.0), 20.0);
      expect(couponPercent.calculateDiscount(200.0), 30.0);
    });

    test('StoreSettingsModel correctly calculates free delivery threshold', () {
      const settings = StoreSettingsModel(
        deliveryFee: 15.0,
        minOrderAmount: 50.0,
        freeDeliveryThreshold: 150.0,
      );

      expect(settings.calculateActualDeliveryFee(100.0), 15.0);
      expect(settings.calculateActualDeliveryFee(150.0), 0.0);
      expect(settings.calculateActualDeliveryFee(200.0), 0.0);
    });

    test('OrderModel and OrderStatus parse stages correctly', () {
      final json = {
        'id': 'ord-123',
        'orderNumber': 'ORD-2026-0001',
        'status': 'ON_THE_WAY',
        'subtotal': 120.0,
        'deliveryFee': 15.0,
        'total': 135.0,
        'customerName': 'أحمد السالم',
        'customerPhone': '0501234567',
        'deliveryAddress': 'حي الياقوت، أبحر الشمالية',
        'createdAt': '2026-08-27T10:00:00.000Z',
        'items': [
          {
            'id': 'item-1',
            'productId': 'prod-1',
            'productName': 'خبز صامولي',
            'productImage': '',
            'price': 5.0,
            'quantity': 2,
            'total': 10.0,
          }
        ]
      };

      final order = OrderModel.fromJson(json);
      expect(order.orderNumber, 'ORD-2026-0001');
      expect(order.status, OrderStatus.onTheWay);
      expect(order.status.customerStage, 2);
      expect(order.status.isActive, true);
      expect(order.items.length, 1);
    });

    test('UserModel correctly parses Staff and Driver roles', () {
      final staffJson = {
        'id': 'user-staff',
        'email': 'staff@durra.com',
        'name': 'موظف التجهيز',
        'phone': '0555555555',
        'role': 'STAFF',
      };

      final staff = UserModel.fromJson(staffJson);
      expect(staff.role, UserRole.staff);
      expect(staff.name, 'موظف التجهيز');
    });

    test('OrdersState correctly filters orders by active and past states', () {
      final order1 = OrderModel(
        id: '1',
        orderNumber: 'ORD-1',
        status: OrderStatus.pending,
        subtotal: 50,
        deliveryFee: 15,
        total: 65,
        customerName: 'علي',
        customerPhone: '050',
        deliveryAddress: 'أبحر',
        createdAt: DateTime.now(),
      );
      final order2 = OrderModel(
        id: '2',
        orderNumber: 'ORD-2',
        status: OrderStatus.delivered,
        subtotal: 70,
        deliveryFee: 0,
        total: 70,
        customerName: 'سارة',
        customerPhone: '055',
        deliveryAddress: 'أبحر',
        createdAt: DateTime.now(),
      );

      final state = OrdersState(orders: [order1, order2]);
      expect(state.activeOrders.length, 1);
      expect(state.activeOrders.first.id, '1');
      expect(state.pastOrders.length, 1);
      expect(state.pastOrders.first.id, '2');
    });

    test('DriverState calculates active orders and cash collection correctly', () {
      final assignedOrder = OrderModel(
        id: 'd-1',
        orderNumber: 'ORD-D1',
        status: OrderStatus.onTheWay,
        paymentMethod: 'CASH',
        subtotal: 90,
        deliveryFee: 15,
        total: 105,
        customerName: 'سالم',
        customerPhone: '050',
        deliveryAddress: 'أبحر',
        createdAt: DateTime.now(),
      );
      final deliveredCashOrder = OrderModel(
        id: 'd-2',
        orderNumber: 'ORD-D2',
        status: OrderStatus.delivered,
        paymentMethod: 'CASH',
        subtotal: 50,
        deliveryFee: 15,
        total: 65,
        customerName: 'فهد',
        customerPhone: '055',
        deliveryAddress: 'أبحر',
        createdAt: DateTime.now(),
      );

      final driverState = DriverState(orders: [assignedOrder, deliveredCashOrder]);
      expect(driverState.activeOrders.length, 1);
      expect(driverState.activeOrders.first.id, 'd-1');
      expect(driverState.completedOrders.length, 1);
      expect(driverState.totalCashCollected, 65.0);
    });

    test('Store constant location is centered in Abhar', () {
      expect(AppConstants.storeLatitude, 21.7645);
      expect(AppConstants.storeLongitude, 39.1234);
    });

    test('AdminState correctly computes KPI metrics and user filters', () {
      final orderDelivered = OrderModel(
        id: 'adm-1',
        orderNumber: 'ORD-A1',
        status: OrderStatus.delivered,
        subtotal: 100,
        deliveryFee: 15,
        total: 115,
        customerName: 'فهد',
        customerPhone: '050',
        deliveryAddress: 'أبحر الشمالية',
        createdAt: DateTime.now(),
      );
      final orderPending = OrderModel(
        id: 'adm-2',
        orderNumber: 'ORD-A2',
        status: OrderStatus.pending,
        subtotal: 50,
        deliveryFee: 15,
        total: 65,
        customerName: 'سارة',
        customerPhone: '055',
        deliveryAddress: 'أبحر الشمالية',
        createdAt: DateTime.now(),
      );

      const userAdmin = UserModel(
        id: 'u1',
        email: 'admin@durra.com',
        name: 'المدير العام',
        phone: '0500000000',
        role: UserRole.admin,
      );
      const userDriver = UserModel(
        id: 'u2',
        email: 'driver@durra.com',
        name: 'مندوب التوصيل',
        phone: '0511111111',
        role: UserRole.driver,
      );

      final adminState = AdminState(
        orders: [orderDelivered, orderPending],
        users: const [userAdmin, userDriver],
      );

      expect(adminState.totalOrdersCount, 2);
      expect(adminState.totalRevenue, 115.0);
      expect(adminState.deliveredOrdersCount, 1);
      expect(adminState.pendingOrdersCount, 1);
      expect(adminState.averageOrderValue, 115.0);
    });
  });
}
