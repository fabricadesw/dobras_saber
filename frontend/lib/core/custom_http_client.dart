import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class CustomHttpClient {
  final http.Client _client = http.Client();
  final _storage = const FlutterSecureStorage();

  Future<Map<String, String>> _getHeaders({Map<String, String>? extraHeaders}) async {
    final token = await _storage.read(key: 'jwt_token');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }

    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }

    return headers;
  }

  Future<http.Response> get(Uri url) async {
    final headers = await _getHeaders();
    return await _client.get(url, headers: headers);
  }

  Future<http.Response> post(Uri url, {Object? body}) async {
    final headers = await _getHeaders();
    return await _client.post(
      url,
      headers: headers,
      body: body != null ? jsonEncode(body) : null,
    );
  }

  Future<http.Response> put(Uri url, {Object? body}) async {
    final headers = await _getHeaders();
    return await _client.put(
      url,
      headers: headers,
      body: body != null ? jsonEncode(body) : null,
    );
  }

  /// Envia um arquivo como multipart/form-data (upload), com o token de login.
  Future<http.Response> enviarArquivo(
    Uri url, {
    required String campo,
    required List<int> bytes,
    required String nomeArquivo,
    Map<String, String> campos = const {},
  }) async {
    final token = await _storage.read(key: 'jwt_token');
    final request = http.MultipartRequest('POST', url)
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(campos) // campos de texto enviados junto com o arquivo
      ..files.add(http.MultipartFile.fromBytes(campo, bytes, filename: nomeArquivo));
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    final streamed = await _client.send(request);
    return http.Response.fromStream(streamed);
  }

  Future<http.Response> delete(Uri url) async {
    final headers = await _getHeaders();
    return await _client.delete(url, headers: headers);
  }
}