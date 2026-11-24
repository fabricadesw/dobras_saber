// T2 — Apoio aos testes de widget: login simulado e API simulada.
// Nenhum servidor é usado: o token vai para o armazenamento seguro "de mentira"
// e as chamadas HTTP são respondidas por um MockClient (pacote http).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/dashboard_provider.dart';
import 'package:frontend/providers/publicacao_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

/// Pessoas usadas nos cenários (mesmos ids em todos os testes).
class Pessoa {
  final int id;
  final String nome;
  final String email;
  final String perfil;
  const Pessoa(this.id, this.nome, this.email, this.perfil);

  Map<String, dynamic> get json =>
      {'id': id, 'nome': nome, 'email': email, 'perfil': perfil, 'status': 'ativo'};
  Map<String, dynamic> get resumo => {'id': id, 'nome': nome};
}

const alunoAutor = Pessoa(5, 'Aluno B', 'alunoB@ifrs.edu.br', 'estudante');
const outroAluno = Pessoa(6, 'Aluna C', 'alunaC@ifrs.edu.br', 'estudante');
const coordenadora = Pessoa(10, 'Profa. Ana', 'ana@ifrs.edu.br', 'professor');
const colaborador = Pessoa(11, 'Prof. Beto', 'beto@ifrs.edu.br', 'professor');
const profDeFora = Pessoa(12, 'Profa. Carla', 'carla@ifrs.edu.br', 'professor');
const admin = Pessoa(1, 'Admin', 'admin@ifrs.edu.br', 'administrador');

/// JWT no formato do backend (sub = e-mail, perfil, id). A assinatura não é
/// conferida pelo app, então qualquer texto serve.
String tokenFalso(Pessoa p) {
  String parte(Map<String, dynamic> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
  return '${parte({'alg': 'HS256', 'typ': 'JWT'})}.${parte({'sub': p.email, 'perfil': p.perfil, 'id': p.id, 'exp': exp})}.assinatura';
}

/// Login simulado: [quem] = null é visitante (sem login).
Future<AuthProvider> entrarComo(WidgetTester tester, Pessoa? quem) async {
  FlutterSecureStorage.setMockInitialValues(quem == null ? {} : {'jwt_token': tokenFalso(quem)});
  final auth = AuthProvider();
  await tester.runAsync(() => auth.verificarSessao());
  return auth;
}

/// API simulada: responde pelo caminho da URL (sem a query). Rotas desconhecidas -> 404.
MockClient apiFalsa(Map<String, Object> rotas) {
  return MockClient((req) async {
    final corpo = rotas[req.url.path];
    if (corpo == null) {
      return http.Response(jsonEncode({'detail': 'Rota não simulada: ${req.method} ${req.url.path}'}), 404);
    }
    return http.Response.bytes(utf8.encode(jsonEncode(corpo)), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});
  });
}

/// Monta [tela] com os providers do app, respondendo às chamadas HTTP com [rotas].
/// Por padrão numa janela grande (layout de computador); [tamanho] simula celular ou tablet.
Future<void> montarTela(
  WidgetTester tester, {
  required Widget tela,
  required AuthProvider auth,
  required Map<String, Object> rotas,
  Size tamanho = const Size(1400, 2400),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await http.runWithClient(() async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider(create: (_) => PublicacaoProvider()),
          // Usado pelo Painel/Dashboard (R3: telas estreitas)
          ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ],
        child: MaterialApp(home: tela),
      ),
    );
    await tester.pumpAndSettle();
  }, () => apiFalsa(rotas));
}
