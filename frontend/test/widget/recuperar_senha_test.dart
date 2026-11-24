// E4 — Testes de widget: recuperação de senha (RF-GER-01, modo de desenvolvimento).
// Rodam sem API:  flutter test test/widget
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/publicacao_provider.dart';
import 'package:frontend/views/login_screen.dart';
import 'package:frontend/views/recuperar_senha_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'apoio/api_falsa.dart';

/// API simulada só das duas rotas de recuperação. [codigoCerto] é o único aceito.
MockClient apiRecuperacao({String codigoCerto = 'ABC123', List<String>? chamadas}) {
  return MockClient((req) async {
    chamadas?.add(req.url.path);
    final corpo = jsonDecode(req.body) as Map<String, dynamic>;
    http.Response json(Object dados, int status) =>
        http.Response.bytes(utf8.encode(jsonEncode(dados)), status, headers: {'content-type': 'application/json'});

    if (req.url.path == '/usuarios/esqueci-senha') {
      return json({'mensagem': 'Se o e-mail estiver cadastrado, um código de recuperação foi gerado.'}, 200);
    }
    if (req.url.path == '/usuarios/redefinir-senha') {
      if (corpo['token'] != codigoCerto) {
        return json({'detail': 'Código inválido ou expirado. Solicite um novo código.'}, 400);
      }
      return json({'mensagem': 'Senha redefinida com sucesso. Entre com a nova senha.'}, 200);
    }
    return json({'detail': 'Rota não simulada'}, 404);
  });
}

Future<void> montar(WidgetTester tester, Widget tela, MockClient api) async {
  tester.view.physicalSize = const Size(1200, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final auth = await entrarComo(tester, null);
  await http.runWithClient(() async {
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider(create: (_) => PublicacaoProvider()),
      ],
      child: MaterialApp(home: tela),
    ));
    await tester.pumpAndSettle();
  }, () => api);
}

Finder campo(String rotulo) => find.widgetWithText(TextFormField, rotulo);

Future<void> tocar(WidgetTester tester, Finder alvo, MockClient api) async {
  await http.runWithClient(() async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }, () => api);
}

Future<void> irParaPasso2(WidgetTester tester, MockClient api) async {
  await tester.enterText(campo('E-mail'), 'aluna@teste.com');
  await tocar(tester, find.text('Enviar código'), api);
}

void main() {
  testWidgets('o link "Esqueci minha senha" do login abre a recuperação', (tester) async {
    final api = apiRecuperacao();
    await montar(tester, const LoginScreen(), api);
    await tocar(tester, find.text('Esqueci minha senha'), api);
    expect(find.text('Recuperar senha'), findsOneWidget);
    expect(find.text('Passo 1 de 2 — Seu e-mail'), findsOneWidget);
  });

  testWidgets('passo 1: e-mail inválido não chama a API', (tester) async {
    final chamadas = <String>[];
    final api = apiRecuperacao(chamadas: chamadas);
    await montar(tester, const RecuperarSenhaScreen(), api);
    await tester.enterText(campo('E-mail'), 'sem-arroba');
    await tocar(tester, find.text('Enviar código'), api);
    expect(find.text('Informe um e-mail válido'), findsOneWidget);
    expect(chamadas, isEmpty);
  });

  testWidgets('passo 1 avança para o passo 2 com o aviso do modo de desenvolvimento', (tester) async {
    final chamadas = <String>[];
    final api = apiRecuperacao(chamadas: chamadas);
    await montar(tester, const RecuperarSenhaScreen(), api);
    await irParaPasso2(tester, api);
    expect(chamadas, ['/usuarios/esqueci-senha']);
    expect(find.text('Passo 2 de 2 — Nova senha'), findsOneWidget);
    expect(find.textContaining('vale por 30 minutos'), findsOneWidget);
    expect(find.textContaining('código é entregue pela administração'), findsOneWidget);
  });

  testWidgets('passo 2: senha curta e senhas diferentes são barradas na tela', (tester) async {
    final chamadas = <String>[];
    final api = apiRecuperacao(chamadas: chamadas);
    await montar(tester, const RecuperarSenhaScreen(), api);
    await irParaPasso2(tester, api);

    await tester.enterText(campo('Código de recuperação'), 'ABC123');
    await tester.enterText(campo('Nova senha'), '123');
    await tester.enterText(campo('Confirme a nova senha'), '456');
    await tocar(tester, find.text('Redefinir senha'), api);
    expect(find.text('A senha precisa ter pelo menos 6 caracteres'), findsOneWidget);
    expect(find.text('As senhas não conferem'), findsOneWidget);
    expect(chamadas, ['/usuarios/esqueci-senha']); // redefinir não foi chamado
  });

  testWidgets('código errado mostra a mensagem da API', (tester) async {
    final api = apiRecuperacao();
    await montar(tester, const RecuperarSenhaScreen(), api);
    await irParaPasso2(tester, api);
    await tester.enterText(campo('Código de recuperação'), 'ERRADO');
    await tester.enterText(campo('Nova senha'), 'novaSenha1');
    await tester.enterText(campo('Confirme a nova senha'), 'novaSenha1');
    await tocar(tester, find.text('Redefinir senha'), api);
    expect(find.text('Código inválido ou expirado. Solicite um novo código.'), findsOneWidget);
    expect(find.text('Passo 2 de 2 — Nova senha'), findsOneWidget);
  });

  testWidgets('sucesso volta ao login com aviso e o e-mail preenchido', (tester) async {
    final api = apiRecuperacao();
    await montar(tester, const LoginScreen(), api);
    await tocar(tester, find.text('Esqueci minha senha'), api);
    await irParaPasso2(tester, api);
    await tester.enterText(campo('Código de recuperação'), 'ABC123');
    await tester.enterText(campo('Nova senha'), 'novaSenha1');
    await tester.enterText(campo('Confirme a nova senha'), 'novaSenha1');
    await tocar(tester, find.text('Redefinir senha'), api);

    expect(find.text('Recuperar senha'), findsNothing); // voltou ao login
    expect(find.text('Senha redefinida. Entre com a nova senha.'), findsOneWidget);
    expect(find.text('aluna@teste.com'), findsOneWidget); // e-mail já preenchido
  });

  testWidgets('"pedir outro" volta ao passo 1', (tester) async {
    final api = apiRecuperacao();
    await montar(tester, const RecuperarSenhaScreen(), api);
    await irParaPasso2(tester, api);
    await tocar(tester, find.text('Não recebi o código / pedir outro'), api);
    expect(find.text('Passo 1 de 2 — Seu e-mail'), findsOneWidget);
  });
}
