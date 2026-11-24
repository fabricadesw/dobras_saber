import 'dart:convert';
import '../core/api_resposta.dart';
import '../core/app_config.dart';
import '../core/custom_http_client.dart';
import '../models/publicacao.dart';

class DashboardService {
  final CustomHttpClient _http = CustomHttpClient();

  /// GET /dashboard/estatisticas (administrador e professor)
  Future<Map<String, dynamic>> obterEstatisticas() async {
    final uri = Uri.parse('${AppConfig.baseUrl}/dashboard/estatisticas');
    final response = await _http.get(uri);

    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } else {
      throw Exception(response.statusCode >= 500
          ? mensagemErroServidor
          : "Não foi possível carregar as estatísticas. Tente atualizar a página.");
    }
  }

  /// GET /publicacoes/pendentes — publicações aguardando avaliação, das mais antigas para as mais novas
  Future<List<Publicacao>> listarPendentes({int limite = 5}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/pendentes')
        .replace(queryParameters: {'limite': limite.toString()});
    final response = await _http.get(uri);

    if (response.statusCode == 200) {
      final List<dynamic> body = jsonDecode(utf8.decode(response.bodyBytes));
      return body.map((json) => Publicacao.fromJson(json as Map<String, dynamic>)).toList();
    } else {
      throw Exception(response.statusCode >= 500
          ? mensagemErroServidor
          : "Não foi possível carregar a fila de revisão. Tente atualizar a página.");
    }
  }
}
