class AppConstants {
  // Use 10.0.2.2 for Android emulator, localhost for iOS simulator or web / Windows desktop
  static const String defaultBaseUrl = 'https://durra-abhar.com';
  static const String windowsBaseUrl = 'https://durra-abhar.com';
  
  // Official Brand Identity
  static const String appName = 'درة أبحر';
  static const String appTitle = 'درة أبحر | سوبرماركت ومخابز';
  static const String storeName = 'أسواق ومخابز درة أبحر';
  static const String storeSubtitle = 'طازج وفاخر يومياً إلى باب منزلك في أبحر وجدة';
  static const String whatsappNumber = '+966500000000';
  static const String storePhone = '+966500000000';

  // Abhar store location
  static const double storeLatitude = 21.7645;
  static const double storeLongitude = 39.1234;
  static const String storeAddress = 'حي الياقوت، أبحر الشمالية، جدة';

  // Storage keys
  static const String tokenKey = 'durra_auth_token';
  static const String userKey = 'durra_user_data';
  static const String cartKey = 'durra_cart_items';
  static const String themeKey = 'durra_theme_mode';

  /// Resolves the socket.io server url
  static String get socketServerUrl {
    const envUrl = String.fromEnvironment('SOCKET_SERVER_URL');
    if (envUrl.isNotEmpty) return envUrl;
    const apiEnv = String.fromEnvironment('API_BASE_URL');
    if (apiEnv.isNotEmpty) return apiEnv;
    return defaultBaseUrl;
  }

  /// Resolves relative image paths (e.g. /images/products/...) to absolute network URLs
  static String resolveImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return '';
    var trimmed = url.trim();

    // If it's already an absolute URL
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      // Force https for our domain
      if (trimmed.startsWith('http://durra-abhar.com')) {
        trimmed = trimmed.replaceFirst('http://', 'https://');
      }
      return Uri.encodeFull(trimmed);
    }

    const envUrl = String.fromEnvironment('API_BASE_URL');
    final baseUrl = (envUrl.isNotEmpty ? envUrl : defaultBaseUrl)
        .replaceAll(RegExp(r'/+$'), '');

    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return Uri.encodeFull('$baseUrl$cleanPath');
  }
}
