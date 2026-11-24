import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/app_config.dart';
import '../core/custom_http_client.dart';
import '../models/usuario.dart';

/// Gestão de usuários (rotas exclusivas do administrador), mais a lista de
/// professores usada para montar a equipe dos projetos (professor e admin).
class UsuarioService {
  final CustomHttpClient _http = CustomHttpClient();

  String get _base => '${AppConfig.baseUrl}/usuarios';

  Future<List<Usuario>> listar({String? perfil, String? status, String? busca}) async {
    final params = <String, String>{
      if (perfil != null && perfil.isNotEmpty) 'perfil': perfil,
      if (status != null && status.isNotEmpty) 'status': status,
      if (busca != null && busca.trim().isNotEmpty) 'busca': busca.trim(),
    };
    final uri = Uri.parse('$_base/').replace(queryParameters: params.isEmpty ? null : params);
    final res = await _http.get(uri);
    final List<dynamic> lista = _decodificar(res, 'listar usuários');
    return lista.map((j) => Usuario.fromJson(j as Map<String, dynamic>)).toList();
  }

  /// GET /usuarios/professores: professores ativos (para coordenador e colaboradores).
  Future<List<Usuario>> listarProfessores({String? busca}) async {
    final params = <String, String>{
      if (busca != null && busca.trim().isNotEmpty) 'busca': busca.trim(),
    };
    final uri = Uri.parse('$_base/professores').replace(queryParameters: params.isEmpty ? null : params);
    final List<dynamic> lista = _decodificar(await _http.get(uri), 'listar professores');
    return lista.map((j) => Usuario.fromJson(j as Map<String, dynamic>)).toList();
  }

  /// "Novo usuário" do admin: a conta já nasce ativa, com o perfil escolhido.
  Future<Usuario> criar({
    required String nome,
    required String email,
    required String senha,
    required String perfil,
  }) async {
    final res = await _http.post(Uri.parse('$_base/'), body: {
      'nome': nome,
      'email': email,
      'senha': senha,
      'perfil': perfil,
    });
    return Usuario.fromJson(_decodificar(res, 'criar usuário'));
  }

  /// Envia só os campos informados. Senha vazia não é alterada.
  Future<Usuario> atualizar(
    int id, {
    String? nome,
    String? email,
    String? perfil,
    String? senha,
  }) async {
    final res = await _http.put(Uri.parse('$_base/$id'), body: {
      if (nome != null) 'nome': nome,
      if (email != null) 'email': email,
      if (perfil != null) 'perfil': perfil,
      if (senha != null && senha.isNotEmpty) 'senha': senha,
    });
    return Usuario.fromJson(_decodificar(res, 'atualizar usuário'));
  }

  Future<void> desativar(int id) async {
    _decodificar(await _http.delete(Uri.parse('$_base/$id')), 'desativar usuário');
  }

  Future<Usuario> reativar(int id) async {
    final res = await _http.post(Uri.parse('$_base/$id/reativar'));
    return Usuario.fromJson(_decodificar(res, 'reativar usuário'));
  }

  Future<Usuario> aprovar(int id) async {
    final res = await _http.post(Uri.parse('$_base/$id/aprovar'));
    return Usuario.fromJson(_decodificar(res, 'aprovar cadastro'));
  }

  Future<void> recusar(int id) async {
    _decodificar(await _http.delete(Uri.parse('$_base/$id/recusar')), 'recusar cadastro');
  }

  /// Converte a resposta em JSON ou lança Exception com a mensagem da API.
  dynamic _decodificar(http.Response res, String acao) {
    final corpo = res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return corpo;

    var mensagem = 'Erro ao $acao (${res.statusCode}).';
    final detalhe = corpo is Map ? corpo['detail'] : null;
    if (detalhe is String) {
      mensagem = detalhe;
    } else if (detalhe is List && detalhe.isNotEmpty && detalhe.first is Map) {
      // Erros de validação do FastAPI (422), ex.: e-mail inválido
      mensagem = (detalhe.first as Map)['msg']?.toString() ?? mensagem;
    }
    throw Exception(mensagem);
  }
}
