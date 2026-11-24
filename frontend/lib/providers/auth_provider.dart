import 'package:flutter/material.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../services/auth_service.dart';

/// Converte nomes antigos de perfil (de tokens gerados antes da padronização)
/// para os valores atuais da API: administrador, professor, estudante.
String normalizarPerfil(String? perfil) {
  final p = (perfil ?? '').trim().toLowerCase();
  switch (p) {
    case 'administrador':
    case 'admin':
    case 'adm':
      return 'administrador';
    case 'professor':
    case 'professor coordenador':
    case 'professor_coordenador':
    case 'coordenador':
    case 'docente':
      return 'professor';
    default:
      return 'estudante';
  }
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool _carregando = false;
  bool _autenticado = false;
  String? _email;
  String? _perfil;
  int? _usuarioId; // vem do token (campo "id"); usado nas regras de equipe do projeto
  String? _erro;

  bool get carregando => _carregando;
  bool get autenticado => _autenticado;
  String? get email => _email;
  String? get perfil => _perfil;
  int? get usuarioId => _usuarioId;
  bool get isAdmin => _autenticado && _perfil == 'administrador';
  bool get isProfessor => _autenticado && _perfil == 'professor';
  bool get isEstudante => _autenticado && _perfil == 'estudante';
  /// Admin ou professor: podem ver e gerenciar todas as publicações.
  bool get isGestor => isAdmin || isProfessor;
  String? get erro => _erro;

  static int? _idDoToken(Map<String, dynamic> token) {
    final id = token['id'];
    if (id is num) return id.toInt();
    return int.tryParse(id?.toString() ?? '');
  }

  Future<void> verificarSessao() async {
    final token = await _authService.getToken();
    if (token != null && !JwtDecoder.isExpired(token)) {
      Map<String, dynamic> decodedToken = JwtDecoder.decode(token);
      _email = decodedToken['sub'];
      _perfil = normalizarPerfil(decodedToken['perfil']);
      _usuarioId = _idDoToken(decodedToken);
      _autenticado = true;
    } else {
      await _authService.logout();
      _autenticado = false;
    }
    notifyListeners();
  }

  Future<bool> login(String emailInput, String passwordInput) async {
    _carregando = true;
    _erro = null;
    notifyListeners();

    final resultado = await _authService.login(emailInput, passwordInput);

    _carregando = false;
    if (resultado['sucesso']) {
      _autenticado = true;
      _email = resultado['email'];
      _perfil = normalizarPerfil(resultado['perfil']);
      final token = resultado['token'];
      _usuarioId = token is String ? _idDoToken(JwtDecoder.decode(token)) : null;
      notifyListeners();
      return true;
    } else {
      _erro = resultado['mensagem'];
      notifyListeners();
      return false;
    }
  }

  // --- NOVO MÉTODO DE CADASTRO ---
  Future<bool> cadastrar(Map<String, dynamic> dadosCadastro) async {
    _carregando = true;
    _erro = null;
    notifyListeners();

    final resultado = await _authService.cadastrar(dadosCadastro);

    _carregando = false;
    if (resultado['sucesso']) {
      notifyListeners();
      return true;
    } else {
      _erro = resultado['mensagem'] ?? 'Falha ao realizar o cadastro.';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _autenticado = false;
    _email = null;
    _perfil = null;
    _usuarioId = null;
    notifyListeners();
  }
}