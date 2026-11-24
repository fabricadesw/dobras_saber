import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import '../core/app_config.dart';

class AuthService {
  final _storage = const FlutterSecureStorage();

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse('${AppConfig.baseUrl}/auth/login');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'username': email,
          'password': password,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['access_token'];

        // Salva o token JWT de forma segura
        await _storage.write(key: 'jwt_token', value: token);

        // Decodifica as informações do Payload
        Map<String, dynamic> decodedToken = JwtDecoder.decode(token);
        return {
          'sucesso': true,
          'token': token,
          'email': decodedToken['sub'],
          'perfil': decodedToken['perfil'] ?? 'usuario',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'sucesso': false,
          'mensagem': errorData['detail'] ?? 'Erro ao realizar login.',
        };
      }
    } catch (e) {
      return {
        'sucesso': false,
        'mensagem': 'Não foi possível conectar ao servidor.',
      };
    }
  }

  // --- NOVO MÉTODO DE CADASTRO ---
  Future<Map<String, dynamic>> cadastrar(Map<String, dynamic> dadosCadastro) async {
    // Cadastro público: estudante fica ativo; professor fica pendente até o admin aprovar
    final url = Uri.parse('${AppConfig.baseUrl}/usuarios/');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nome': dadosCadastro['nome'],
          'email': dadosCadastro['email'],
          'senha': dadosCadastro['senha'],
          'perfil': dadosCadastro['perfil'] ?? 'estudante',
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'sucesso': true,
          'mensagem': 'Cadastro realizado com sucesso!',
        };
      } else {
        final errorData = jsonDecode(response.body);
        String mensagemErro = 'Erro ao realizar cadastro.';

        if (errorData['detail'] is String) {
          mensagemErro = errorData['detail'];
        } else if (errorData['detail'] is List && errorData['detail'].isNotEmpty) {
          mensagemErro = errorData['detail'][0]['msg'] ?? mensagemErro;
        }

        return {
          'sucesso': false,
          'mensagem': mensagemErro,
        };
      }
    } catch (e) {
      return {
        'sucesso': false,
        'mensagem': 'Falha na conexão com o servidor. Verifique se a API está rodando.',
      };
    }
  }

  // --- RECUPERAÇÃO DE SENHA (RF-GER-01, modo de desenvolvimento) ---
  // O código é exibido no terminal do servidor; o envio por e-mail é trabalho futuro.

  /// POST /usuarios/esqueci-senha — devolve a mensagem da API (a mesma para qualquer e-mail).
  Future<String> solicitarCodigo(String email) async {
    final res = await http.post(
      Uri.parse('${AppConfig.baseUrl}/usuarios/esqueci-senha'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    return _mensagemOuErro(res, 'Não foi possível solicitar o código.');
  }

  /// POST /usuarios/redefinir-senha — troca a senha com o código (uso único, 30 minutos).
  Future<String> redefinirSenha(String email, String codigo, String novaSenha) async {
    final res = await http.post(
      Uri.parse('${AppConfig.baseUrl}/usuarios/redefinir-senha'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'token': codigo, 'nova_senha': novaSenha}),
    );
    return _mensagemOuErro(res, 'Não foi possível redefinir a senha.');
  }

  /// Sucesso: devolve "mensagem". Erro: lança Exception com o "detail" da API.
  String _mensagemOuErro(http.Response res, String padrao) {
    dynamic corpo;
    try {
      corpo = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      corpo = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return (corpo is Map ? corpo['mensagem']?.toString() : null) ?? 'Operação concluída.';
    }
    final detalhe = corpo is Map ? corpo['detail'] : null;
    if (detalhe is String) throw Exception(detalhe);
    if (detalhe is List && detalhe.isNotEmpty) {
      // 422 do FastAPI (ex.: e-mail inválido, senha curta)
      throw Exception('Verifique os dados informados (e-mail válido e senha com pelo menos 6 caracteres).');
    }
    throw Exception(padrao);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  Future<void> logout() async {
    await _storage.delete(key: 'jwt_token');
  }
}