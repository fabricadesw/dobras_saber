import '../core/api_resposta.dart';
import '../core/app_config.dart';
import '../core/custom_http_client.dart';
import '../models/categoria.dart';

/// Tipos de projeto (categorias). A lista é fixa no backend (R13): só leitura.
class CategoriaService {
  final CustomHttpClient _http = CustomHttpClient();

  String get _base => '${AppConfig.baseUrl}/categorias';

  /// GET /categorias/ (público), em ordem alfabética.
  Future<List<Categoria>> listarCategorias() async {
    final res = await _http.get(Uri.parse('$_base/'));
    final List<dynamic> lista = decodificarResposta(res, 'listar categorias');
    final categorias = lista.map((j) => Categoria.fromJson(j as Map<String, dynamic>)).toList();
    categorias.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return categorias;
  }
}
