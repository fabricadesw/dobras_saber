import 'package:flutter/foundation.dart';

class AppConfig {
  /// Endereço da API definido no build (R14, v1.0.3-tcc).
  /// Ex.: flutter build web --dart-define=API_URL=/api
  /// Sem o parâmetro, mantém o comportamento de desenvolvimento.
  static const String _apiUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_apiUrl.isNotEmpty) return _apiUrl;
    if (kIsWeb) {
      return "http://127.0.0.1:8000";
    } else {
      return "http://10.0.2.2:8000";
    }
  }

  static const String appTitle = "Dobras do Saber";
}
