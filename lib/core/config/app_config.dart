/// Konfigurasi runtime aplikasi yang disuntikkan melalui `--dart-define`.
class AppConfig {
  const AppConfig._();

  /// Aktifkan mode mock secara eksplisit dengan:
  /// `flutter run --dart-define=USE_MOCK=true`
  static const bool forceMockBackend = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: false,
  );

  /// Gunakan Firebase Storage bucket (butuh paket Blaze) hanya jika diaktifkan:
  /// `--dart-define=USE_FIREBASE_STORAGE=true`.
  /// Default `false` agar aplikasi berjalan 100% gratis di paket Firebase Spark.
  static const bool useFirebaseStorage = bool.fromEnvironment(
    'USE_FIREBASE_STORAGE',
    defaultValue: false,
  );

  /// Nama aplikasi & user-agent paket sesuai kebijakan OpenStreetMap.
  static const String appName = 'PetaBanjir';
  static const String appVersion = '1.0.0';
  static const String osmUserAgentPackage = String.fromEnvironment(
    'OSM_USER_AGENT',
    defaultValue: 'id.petabanjir.app',
  );
}
