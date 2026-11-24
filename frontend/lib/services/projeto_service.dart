import '../core/api_resposta.dart';
import '../core/app_config.dart';
import '../core/custom_http_client.dart';
import '../models/projeto.dart';

class ProjetoService {
  final CustomHttpClient _http = CustomHttpClient();

  String get _base => '${AppConfig.baseUrl}/projetos';

  /// GET /projetos/ (público), em ordem alfabética.
  /// Os arquivados ficam de fora, a não ser com [incluirArquivados] (usado no painel).
  Future<List<Projeto>> listarProjetos({bool incluirArquivados = false}) async {
    final uri = Uri.parse('$_base/').replace(queryParameters: incluirArquivados ? {'arquivados': 'true'} : null);
    final res = await _http.get(uri);
    final List<dynamic> lista = decodificarResposta(res, 'listar projetos');
    return lista.map((j) => Projeto.fromJson(j as Map<String, dynamic>)).toList();
  }

  /// POST /projetos/ (administrador e professor). Tipo e área do CNPq são obrigatórios.
  /// O professor que cria vira o coordenador; o administrador informa [coordenadorId].
  Future<Projeto> criarProjeto(
    String nome,
    String? descricao, {
    String? status,
    required int categoriaId,
    required String areaCodigo,
    int? coordenadorId,
  }) async {
    final res = await _http.post(Uri.parse('$_base/'), body: {
      'nome': nome,
      'descricao': descricao,
      if (status != null) 'status': status,
      'categoria_id': categoriaId,
      'area_codigo': areaCodigo,
      if (coordenadorId != null) 'coordenador_id': coordenadorId,
    });
    return Projeto.fromJson(decodificarResposta(res, 'criar projeto'));
  }

  /// PUT /projetos/{id} (coordenador do projeto e administrador)
  Future<Projeto> atualizarProjeto(
    int id, {
    required String nome,
    String? descricao,
    required String status,
    required int categoriaId,
    required String areaCodigo,
  }) async {
    final res = await _http.put(Uri.parse('$_base/$id'), body: {
      'nome': nome,
      'descricao': descricao,
      'status': status,
      'categoria_id': categoriaId,
      'area_codigo': areaCodigo,
    });
    return Projeto.fromJson(decodificarResposta(res, 'atualizar projeto'));
  }

  /// DELETE /projetos/{id} (somente administrador). A API recusa (409) se houver publicações no projeto.
  Future<void> excluirProjeto(int id) async {
    decodificarResposta(await _http.delete(Uri.parse('$_base/$id')), 'excluir projeto');
  }

  // ---------------- Arquivamento ----------------

  /// POST /projetos/{id}/arquivar (coordenador e administrador).
  /// A API recusa (409) se houver publicações em andamento e lista quais são.
  Future<Projeto> arquivarProjeto(int id) async {
    final res = await _http.post(Uri.parse('$_base/$id/arquivar'));
    return Projeto.fromJson(decodificarResposta(res, 'arquivar projeto'));
  }

  /// POST /projetos/{id}/desarquivar: o projeto volta ao status que tinha.
  Future<Projeto> desarquivarProjeto(int id) async {
    final res = await _http.post(Uri.parse('$_base/$id/desarquivar'));
    return Projeto.fromJson(decodificarResposta(res, 'desarquivar projeto'));
  }

  // ---------------- Equipe do projeto ----------------

  /// POST /projetos/{id}/colaboradores (coordenador e administrador)
  Future<Projeto> adicionarColaborador(int projetoId, int usuarioId) async {
    final res = await _http.post(Uri.parse('$_base/$projetoId/colaboradores'), body: {'usuario_id': usuarioId});
    return Projeto.fromJson(decodificarResposta(res, 'adicionar colaborador'));
  }

  /// DELETE /projetos/{id}/colaboradores/{usuarioId} (coordenador e administrador)
  Future<Projeto> removerColaborador(int projetoId, int usuarioId) async {
    final res = await _http.delete(Uri.parse('$_base/$projetoId/colaboradores/$usuarioId'));
    return Projeto.fromJson(decodificarResposta(res, 'remover colaborador'));
  }

  /// PUT /projetos/{id}/coordenador (somente administrador). O coordenador anterior sai da equipe.
  Future<Projeto> trocarCoordenador(int projetoId, int usuarioId) async {
    final res = await _http.put(Uri.parse('$_base/$projetoId/coordenador'), body: {'usuario_id': usuarioId});
    return Projeto.fromJson(decodificarResposta(res, 'definir coordenador'));
  }
}
