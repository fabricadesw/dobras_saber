// R1 — Catálogo em celular, tablet e computador (RNF-02; avaliação heurística P01, P13 e P17).
// Rodam sem API:  flutter test test/widget
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/app_layout.dart';
import 'package:frontend/views/home_screen.dart';

import 'apoio/api_falsa.dart';

const ensino = {'id': 1, 'nome': 'Ensino'};
const pesquisa = {'id': 2, 'nome': 'Pesquisa'};

const celular = Size(390, 1800);
const tablet = Size(800, 1800);
const computador = Size(1400, 2400);

Map<String, dynamic> projeto(int id, String nome, Map<String, dynamic> tipo, String grande, String area) => {
      'id': id,
      'nome': nome,
      'categoria': tipo,
      'area_caminho': [
        {'codigo': '${id}0', 'nome': grande, 'nivel': 1},
        {'codigo': '${id}1', 'nome': area, 'nivel': 2},
      ],
      'classificacao_completa': true,
    };

final redacao = projeto(7, 'Redação no ENEM', ensino, 'Linguística, Letras e Artes', 'Linguística');
final robotica = projeto(8, 'Robótica Educacional', pesquisa, 'Ciências Exatas e da Terra', 'Ciência da Computação');

Map<String, dynamic> aprovada(int id, String titulo, Map<String, dynamic> proj, Map<String, dynamic> tipo) => {
      'id': id,
      'titulo': titulo,
      'resumo': 'Resumo da publicação $id',
      'conteudo': 'Conteúdo',
      'status': 'aprovado',
      'data_criacao': '2026-11-09T10:00:00',
      'autor': alunoAutor.json,
      'categoria': tipo,
      'projeto': proj,
      'produtos': [],
    };

final catalogo = [
  aprovada(1, 'Redações Perfeitas', redacao, ensino),
  aprovada(2, 'Guia de Coesão Textual', redacao, ensino),
  aprovada(3, 'Robô Seguidor de Linha', robotica, pesquisa),
  aprovada(4, 'Sensores com Arduino', robotica, pesquisa),
];

Future<void> abrir(WidgetTester tester, Size tamanho, {Pessoa? quem}) async {
  final auth = await entrarComo(tester, quem);
  await montarTela(
    tester,
    tela: const HomeScreen(),
    auth: auth,
    tamanho: tamanho,
    rotas: {
      '/publicacoes/': catalogo,
      '/categorias/': [ensino, pesquisa],
    },
  );
}

Finder get botaoFiltros => find.widgetWithText(OutlinedButton, 'Filtros');
Finder dentroDoPainel(Finder f) => find.descendant(of: find.byType(BottomSheet), matching: f);

void main() {
  test('larguras padrão: celular < 600 ≤ tablet < 1024 ≤ computador (P17)', () {
    expect(AppLayout.tipoPorLargura(390), TipoTela.celular);
    expect(AppLayout.tipoPorLargura(599), TipoTela.celular);
    expect(AppLayout.tipoPorLargura(600), TipoTela.tablet);
    expect(AppLayout.tipoPorLargura(1023), TipoTela.tablet);
    expect(AppLayout.tipoPorLargura(1024), TipoTela.computador);
    expect(AppLayout.colunasGrade(358), 1);
    expect(AppLayout.colunasGrade(752), 2);
    expect(AppLayout.colunasGrade(1068), 3);
  });

  group('Celular (390 px)', () {
    testWidgets('sem barra lateral: botão "Filtros" no lugar e todos os cards', (tester) async {
      await abrir(tester, celular);
      expect(botaoFiltros, findsOneWidget);
      expect(find.text('TIPO DE PROJETO'), findsNothing); // a barra lateral não aparece
      for (final p in catalogo) {
        expect(find.text(p['titulo'] as String), findsOneWidget);
      }
    });

    testWidgets('o painel de filtros filtra a lista e mostra o filtro ligado como chip (P01)', (tester) async {
      await abrir(tester, celular);
      await tester.tap(botaoFiltros);
      await tester.pumpAndSettle();
      expect(dentroDoPainel(find.text('TIPO DE PROJETO')), findsOneWidget);
      expect(dentroDoPainel(find.text('Ver 4 produtos')), findsOneWidget);

      await tester.tap(dentroDoPainel(find.widgetWithText(InkWell, 'Pesquisa')));
      await tester.pumpAndSettle();
      expect(dentroDoPainel(find.text('Ver 2 produtos')), findsOneWidget);
      expect(dentroDoPainel(find.text('Filtros (1)')), findsOneWidget);

      await tester.tap(dentroDoPainel(find.text('Ver 2 produtos')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Redações Perfeitas'), findsNothing);
      expect(find.text('Robô Seguidor de Linha'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Filtros (1)'), findsOneWidget);
      expect(find.widgetWithText(InputChip, 'Pesquisa'), findsOneWidget);
      expect(find.text('2 de 4 produtos'), findsOneWidget);
    });

    testWidgets('remover o chip ou "Limpar" desliga os filtros', (tester) async {
      await abrir(tester, celular);
      await tester.tap(botaoFiltros);
      await tester.pumpAndSettle();
      await tester.tap(dentroDoPainel(find.widgetWithText(InkWell, 'Ensino')));
      await tester.pumpAndSettle();
      await tester.tap(dentroDoPainel(find.text('Limpar')));
      await tester.pumpAndSettle();
      expect(dentroDoPainel(find.text('Ver 4 produtos')), findsOneWidget);
      await tester.tap(dentroDoPainel(find.text('Ver 4 produtos')));
      await tester.pumpAndSettle();

      await tester.tap(botaoFiltros);
      await tester.pumpAndSettle();
      await tester.tap(dentroDoPainel(find.widgetWithText(InkWell, 'Ensino')));
      await tester.pumpAndSettle();
      await tester.tap(dentroDoPainel(find.text('Ver 2 produtos')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remover filtro de tipo de projeto'));
      await tester.pumpAndSettle();
      expect(find.text('4 produtos'), findsOneWidget);
      expect(botaoFiltros, findsOneWidget);
    });

    testWidgets('cabeçalho em duas linhas: nome curto, "Entrar" e busca na largura toda (P13)', (tester) async {
      await abrir(tester, celular);
      expect(find.text('Dobras do Saber'), findsOneWidget);
      expect(find.text('Dobras do Saber (IFRS Osório)'), findsNothing);
      expect(find.text('Entrar'), findsOneWidget);
      final busca = tester.getRect(find.byType(TextField).first);
      final entrar = tester.getRect(find.text('Entrar'));
      expect(busca.top, greaterThan(entrar.bottom)); // busca embaixo
      expect(busca.width, greaterThan(300)); // quase a largura toda
    });

    testWidgets('logado: Painel vira ícone e o e-mail sai do cabeçalho', (tester) async {
      await abrir(tester, celular, quem: alunoAutor);
      expect(find.byTooltip('Painel'), findsOneWidget);
      expect(find.text(alunoAutor.email), findsNothing);
      expect(find.byTooltip('Sair (${alunoAutor.email})'), findsOneWidget);
    });
  });

  group('Tablet (800 px)', () {
    testWidgets('filtros no botão, cabeçalho numa linha com nome curto', (tester) async {
      await abrir(tester, tablet);
      expect(botaoFiltros, findsOneWidget);
      expect(find.text('TIPO DE PROJETO'), findsNothing);
      expect(find.text('Dobras do Saber'), findsOneWidget);
      final busca = tester.getRect(find.byType(TextField).first);
      final entrar = tester.getRect(find.text('Entrar'));
      expect((busca.center.dy - entrar.center.dy).abs(), lessThan(12)); // mesma linha
    });

    testWidgets('busca no máximo 480 px, sem encostar no nome nem no "Entrar" (R9b)', (tester) async {
      await abrir(tester, tablet);
      final busca = tester.getRect(find.byType(TextField).first);
      expect(busca.width, lessThanOrEqualTo(480));
      expect(busca.left, greaterThan(tester.getRect(find.text('Dobras do Saber')).right));
      expect(busca.right, lessThan(tester.getRect(find.text('Entrar')).left));
    });
  });

  group('Computador (1400 px)', () {
    testWidgets('barra lateral de filtros como antes, sem o botão "Filtros"', (tester) async {
      await abrir(tester, computador);
      expect(botaoFiltros, findsNothing);
      expect(find.text('TIPO DE PROJETO'), findsOneWidget);
      expect(find.text('Dobras do Saber (IFRS Osório)'), findsOneWidget);
    });

    testWidgets('busca com no máximo 480 px, centralizada entre o nome e os botões (R9b)', (tester) async {
      await abrir(tester, computador);
      final busca = tester.getRect(find.byType(TextField).first);
      final nome = tester.getRect(find.text('Dobras do Saber (IFRS Osório)'));
      final entrar = tester.getRect(find.text('Entrar'));
      expect(busca.width, lessThanOrEqualTo(480)); // antes ocupava todo o espaço livre
      expect(busca.width, greaterThan(400));
      expect(busca.left, greaterThan(nome.right));
      expect(busca.right, lessThan(entrar.left));
      // Centralizada: sobra espaço dos dois lados
      expect(busca.left - nome.right, greaterThan(100));
      expect(entrar.left - busca.right, greaterThan(100));
    });
  });
}
