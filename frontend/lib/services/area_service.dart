import '../core/api_resposta.dart';
import '../core/app_config.dart';
import '../core/custom_http_client.dart';
import '../models/area_conhecimento.dart';

/// Consulta a tabela do CNPq no backend. Como ela não muda, as respostas
/// ficam guardadas em memória enquanto o app está aberto.
class AreaService {
  final CustomHttpClient _http = CustomHttpClient();

  static final Map<String, List<AreaConhecimento>> _cacheFilhos = {};

  /// Sem [pai]: as grandes áreas. Com [pai]: os filhos diretos daquele código.
  Future<List<AreaConhecimento>> listar({String? pai}) async {
    final chave = pai ?? '';
    final emCache = _cacheFilhos[chave];
    if (emCache != null) return emCache;

    final uri = Uri.parse('${AppConfig.baseUrl}/areas/')
        .replace(queryParameters: pai == null ? null : {'pai': pai});
    final List<dynamic> lista = decodificarResposta(await _http.get(uri), 'carregar áreas do conhecimento');
    final areas = lista.map((j) => AreaConhecimento.fromJson(j as Map<String, dynamic>)).toList();
    _cacheFilhos[chave] = areas;
    return areas;
  }
}
