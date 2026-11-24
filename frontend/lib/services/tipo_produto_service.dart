import '../core/api_resposta.dart';
import '../core/app_config.dart';
import '../core/custom_http_client.dart';
import '../models/tipo_produto.dart';

class TipoProdutoService {
  final CustomHttpClient _http = CustomHttpClient();

  /// GET /tipos-produto/ (público), na ordem de exibição.
  Future<List<TipoProduto>> listar() async {
    final res = await _http.get(Uri.parse('${AppConfig.baseUrl}/tipos-produto/'));
    final List<dynamic> lista = decodificarResposta(res, 'listar tipos de produto');
    return lista.map((j) => TipoProduto.fromJson(j as Map<String, dynamic>)).toList();
  }
}
