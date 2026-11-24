// Avaliação heurística — Grupo A (correções rápidas).
// P03/P16/P18: mensagens de erro compreensíveis (H9); P11: Enter no login (H7);
// P19: confirmação ao enviar para avaliação pelo detalhe (H4, H5).
// Rodam sem API:  flutter test test/widget
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/api_resposta.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/publicacao_provider.dart';
import 'package:frontend/views/home_screen.dart';
import 'package:frontend/views/login_screen.dart';
import 'package:frontend/views/publicacoes/publicacao_detail_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'apoio/api_falsa.dart';

/// AuthProvider que só conta as tentativas de login (não chama a API).
class AuthQueContaLogin extends AuthProvider {
  final tentativas = <String>[];

  @override
  Future<bool> login(String emailInput, String passwordInput) async {
    tentativas.add(emailInput);
    return false;
  }
}

/// Catálogo com o servidor fora do ar: toda chamada falha na conexão.
Future<void> abrirCatalogoSemServidor(WidgetTester tester) async {
  final auth = await entrarComo(tester, null);
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await http.runWithClient(() async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider(create: (_) => PublicacaoProvider()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }, () => MockClient((_) async => throw http.ClientException('Failed to fetch')));
}

Map<String, dynamic> rascunhoDoAluno() => {
      'id': 3,
      'titulo': 'Redações Perfeitas',
      'resumo': 'Um compilado de redações.',
      'conteudo': 'Texto da publicação',
      'tipo_produto': 'manual',
      'tipo_produto_nome': 'Manual',
      'status': 'rascunho',
      'data_criacao': '2026-11-09T10:00:00',
      'autor': alunoAutor.json,
      'categoria': {'id': 1, 'nome': 'Ensino'},
      'projeto': {
        'id': 7,
        'nome': 'Redação no ENEM',
        'status': 'em_andamento',
        'coordenador': coordenadora.resumo,
        'colaboradores': [colaborador.resumo],
        'arquivado': false,
      },
      'produtos': [],
    };

void main() {
  group('Mensagens de erro (H9)', () {
    test('tira o prefixo técnico "Exception:"', () {
      expect(mensagemDeErro(Exception('Senha incorreta.')), 'Senha incorreta.');
      expect(mensagemDeErro(Exception('Exception: Projeto arquivado.')), 'Projeto arquivado.');
    });

    test('falha de conexão vira frase que diz o que fazer', () {
      expect(mensagemDeErro(http.ClientException('Failed to fetch')), mensagemSemConexao);
      expect(mensagemDeErro(Exception('ClientException: XMLHttpRequest error.')), mensagemSemConexao);
    });

    test('erro 5xx sem código numérico; mensagem da API é mantida', () {
      expect(mensagemDeErro(Exception('Erro ao carregar projetos (500).')), mensagemErroServidor);
      expect(mensagemDeErro(Exception('Erro ao carregar projetos (404).')), 'Erro ao carregar projetos (404).');
      expect(mensagemDeErro(Exception('Escolha o tipo de produto da publicação.')),
          'Escolha o tipo de produto da publicação.');
    });

    test('decodificarResposta usa o "detail" do backend', () {
      final res = http.Response.bytes(utf8.encode(jsonEncode({'detail': 'Somente aprovadas.'})), 400);
      expect(() => decodificarResposta(res, 'arquivar'), throwsA(predicate<Object>((e) => mensagemDeErro(e) == 'Somente aprovadas.')));
    });
  });

  group('Catálogo sem servidor (P18)', () {
    testWidgets('mostra o erro de conexão e "Tentar novamente", não "nenhum produto"', (tester) async {
      await abrirCatalogoSemServidor(tester);
      expect(find.text(mensagemSemConexao), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(find.text('Nenhum produto acadêmico encontrado.'), findsNothing);
    });

    testWidgets('busca e botão de entrar com os textos novos (P04, P13)', (tester) async {
      await abrirCatalogoSemServidor(tester);
      expect(find.widgetWithText(TextField, 'Buscar por título, resumo ou conteúdo...'), findsOneWidget);
      expect(find.text('Entrar'), findsOneWidget);
      expect(find.text('Entrar / Login'), findsNothing);
    });
  });

  group('Login com Enter (P11)', () {
    testWidgets('Enter no campo de senha tenta entrar', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final auth = AuthQueContaLogin();
      await montarTela(tester, tela: const LoginScreen(), auth: auth, rotas: {});

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'alunoB@ifrs.edu.br');
      await tester.enterText(campos.at(1), 'senha123');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(auth.tentativas, ['alunoB@ifrs.edu.br']);
    });

    testWidgets('Enter com campos vazios não tenta entrar (validação)', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final auth = AuthQueContaLogin();
      await montarTela(tester, tela: const LoginScreen(), auth: auth, rotas: {});

      await tester.tap(find.byType(TextFormField).at(1));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(auth.tentativas, isEmpty);
    });
  });

  group('Enviar para avaliação pelo detalhe (P19)', () {
    testWidgets('pede confirmação; "Revisar mais" cancela sem enviar', (tester) async {
      final auth = await entrarComo(tester, alunoAutor);
      await montarTela(
        tester,
        tela: const PublicacaoDetailScreen(publicacaoId: 3),
        auth: auth,
        rotas: {'/publicacoes/3': rascunhoDoAluno()},
      );

      expect(find.text('Submeter para Revisão'), findsNothing);
      await tester.tap(find.text('Enviar para avaliação'));
      await tester.pumpAndSettle();

      expect(find.text('Enviar para avaliação?'), findsOneWidget);
      await tester.tap(find.text('Revisar mais'));
      await tester.pumpAndSettle();

      expect(find.text('Enviar para avaliação?'), findsNothing);
      expect(find.text('Rascunho'), findsWidgets); // continua rascunho
    });
  });
}
