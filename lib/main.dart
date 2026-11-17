import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:toastification/toastification.dart';
import 'core/constants/app_constants.dart';
import 'core/network/api_client.dart';
import 'core/services/notification_service.dart';
import 'core/services/realtime_service.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/driver_repository.dart';
import 'data/repositories/notifications_repository.dart';
import 'data/repositories/orders_repository.dart';
import 'data/repositories/products_repository.dart';
import 'logic/admin/admin_cubit.dart';
import 'logic/auth/auth_bloc.dart';
import 'logic/auth/auth_event.dart';
import 'logic/auth/auth_state.dart';
import 'logic/cart/cart_cubit.dart';
import 'logic/checkout/checkout_cubit.dart';
import 'logic/driver/driver_cubit.dart';
import 'logic/notifications/notifications_cubit.dart';
import 'logic/orders/orders_cubit.dart';
import 'logic/products/products_cubit.dart';
import 'logic/theme/theme_cubit.dart';
import 'logic/locale/locale_cubit.dart';
import 'presentation/auth/login_screen.dart';
import 'presentation/common_widgets/durra_logo.dart';
import 'presentation/shell/app_shell.dart';

/// Global HttpOverrides to bypass SSL handshake errors on devices with outdated root CAs
class DurraHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    HttpOverrides.global = DurraHttpOverrides();
  }

  // Initialize System Notifications
  await NotificationService.instance.initialize();

  final apiClient = ApiClient();
  final authRepository = AuthRepository(apiClient: apiClient);
  final productsRepository = ProductsRepository(apiClient: apiClient);
  final ordersRepository = OrdersRepository(apiClient: apiClient);
  final driverRepository = DriverRepository(apiClient: apiClient);
  final adminRepository = AdminRepository(apiClient: apiClient);
  final notificationsRepository =
      NotificationsRepository(apiClient: apiClient);

  runApp(
    DurraApp(
      authRepository: authRepository,
      productsRepository: productsRepository,
      ordersRepository: ordersRepository,
      driverRepository: driverRepository,
      adminRepository: adminRepository,
      notificationsRepository: notificationsRepository,
    ),
  );
}

class DurraApp extends StatelessWidget {
  final AuthRepository authRepository;
  final ProductsRepository productsRepository;
  final OrdersRepository ordersRepository;
  final DriverRepository driverRepository;
  final AdminRepository adminRepository;
  final NotificationsRepository notificationsRepository;

  const DurraApp({
    super.key,
    required this.authRepository,
    required this.productsRepository,
    required this.ordersRepository,
    required this.driverRepository,
    required this.adminRepository,
    required this.notificationsRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              AuthBloc(authRepository: authRepository)..add(CheckAuthStatus()),
        ),
        BlocProvider(create: (_) => CartCubit()),
        BlocProvider(
          create: (_) =>
              ProductsCubit(productsRepository: productsRepository),
        ),
        BlocProvider(
          create: (_) => OrdersCubit(ordersRepository: ordersRepository),
        ),
        BlocProvider(
          create: (_) =>
              CheckoutCubit(ordersRepository: ordersRepository),
        ),
        BlocProvider(
          create: (_) => DriverCubit(driverRepository: driverRepository),
        ),
        BlocProvider(
          create: (_) => AdminCubit(
            adminRepository: adminRepository,
            productsRepository: productsRepository,
            ordersRepository: ordersRepository,
          ),
        ),
        BlocProvider(
          create: (_) => NotificationsCubit(
            notificationsRepository: notificationsRepository,
          ),
        ),
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => LocaleCubit()),
      ],
      child: ToastificationWrapper(
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return BlocBuilder<LocaleCubit, Locale>(
              builder: (context, currentLocale) {
                return MaterialApp(
                  title: AppConstants.appTitle,
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: themeMode,
                  locale: currentLocale,
                  supportedLocales: const [
                    Locale('ar', 'SA'),
                    Locale('en', 'US'),
                  ],
                  localizationsDelegates: const [
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  home: BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, authState) {
                      if (authState is Authenticated) {
                        return const _AppLifecycleManager(child: AppShell());
                      }
                      if (authState is AuthInitial || authState is AuthLoading) {
                        return const Scaffold(
                          body: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DurraLogo(size: 96, showText: true),
                                SizedBox(height: 24),
                                CircularProgressIndicator(),
                              ],
                            ),
                          ),
                        );
                      }
                      return const LoginScreen();
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _AppLifecycleManager extends StatefulWidget {
  final Widget child;

  const _AppLifecycleManager({required this.child});

  @override
  State<_AppLifecycleManager> createState() => _AppLifecycleManagerState();
}

class _AppLifecycleManagerState extends State<_AppLifecycleManager> {
  StreamSubscription? _orderSubscription;

  @override
  void initState() {
    super.initState();
    // Listen to real-time order status events to automatically refresh orders list
    _orderSubscription =
        RealtimeService.instance.orderUpdateStream.listen((_) {
      if (mounted) {
        context.read<OrdersCubit>().fetchOrders(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, authState) {
        if (authState is Authenticated) {
          final user = authState.user;
          final roleString = user.role.name.toUpperCase();
          // Connect to real-time socket and join personal/role channels
          RealtimeService.instance.connect(
            userId: user.id,
            role: roleString,
          );
          // Preload persistent notifications
          context.read<NotificationsCubit>().loadNotifications(user.id);
        } else if (authState is Unauthenticated) {
          RealtimeService.instance.disconnect();
        }
      },
      child: widget.child,
    );
  }
}
