class Env {
  Env._();

  /// Override at build/run time using:
  /// flutter run --dart-define=API_BASE_URL=http://192.168.1.50:5000/api
  ///
  /// Defaults:
  /// - Android Emulator -> http://10.0.2.2:5000/api
  /// - iOS Simulator    -> http://localhost:5000/api
  /// - Physical Phone   -> http://`<YOUR_PC_LAN_IP>`:5000/api
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );

  static const String appName = 'Mehfil';

  /// Converts relative `/uploads/...` paths returned by Express into full URLs.
  static String resolveMediaUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    final origin = apiBaseUrl.endsWith('/api')
        ? apiBaseUrl.substring(0, apiBaseUrl.length - 4)
        : apiBaseUrl;

    return path.startsWith('/') ? '$origin$path' : '$origin/$path';
  }
}
