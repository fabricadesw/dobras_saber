// T2 — Testes de widget: tela de Projetos do painel.
// Conferem botões por papel na equipe, arquivados e filtros. Rodam sem API:  flutter test test/widget
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/views/painel/projetos_screen.dart';

import 'apoio/api_falsa.dart';

Map<String, dynamic> projeto(
  int id,
  String nome, {
  Pessoa? coord,
  List<Pessoa> colabs = const [],
  bool arquivado = false,
  String status = 'em_andamento',
}) =>
    {
      'id': id,
      'nome': nome,
      'status': status,
      'categoria_id': 1,
      'categoria': {'id': 1, 'nome': 'Ensino'},
      'area_codigo': '80202000',
      'area_caminho': [
        {'codigo': '80000002', 'nome': 'Linguística, Letras e Artes', 'nivel': 1},
      ],
      'classificacao_completa': true,
      'coordenador': coord?.resumo,
      'colaboradores': [for (final c in colabs) c.resumo],
      'arquivado': arquivado,
    };

/// Três projetos: um com equipe, um antigo sem coordenador e um arquivado.
final projetos = [
  projeto(1, 'Redação no ENEM', coord: coordenadora, colabs: [colaborador]),
  projeto(2, 'Projeto Antigo'),
  projeto(3, 'Robótica 2025', coord: coordenadora, arquivado: true, status: 'concluido'),
];

Future<void> abrir(WidgetTester tester, Pessoa quem, {Size tamanho = const Size(1400, 2400)}) async {
  final auth = await entrarComo(tester, quem);
  await montarTela(
    tester,
    tamanho: tamanho,
    tela: const Scaffold(body: ProjetosScreen()),
    auth: auth,
    rotas: {
      '/projetos/': projetos,
      '/categorias/': [
        {'id': 1, 'nome': 'Ensino'},
      ],
    },
  );
}

/// Botão (pelo tooltip) dentro da linha do projeto [nome].
Finder botaoNaLinha(String nome, String tooltip) => find.descendant(
      of: find.ancestor(of: find.text(nome), matching: find.byType(Row)).first,
      matching: find.byTooltip(tooltip),
    );

void main() {
  testWidgets('arquivados ficam escondidos até ligar o filtro', (tester) async {
    await abrir(tester, coordenadora);
    expect(find.text('Redação no ENEM'), findsOneWidget);
    expect(find.text('Projeto Antigo'), findsOneWidget);
    expect(find.text('Robótica 2025'), findsNothing);

    await tester.tap(find.text('Arquivados (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Robótica 2025'), findsOneWidget);
    expect(find.text('Redação no ENEM'), findsNothing);
    expect(find.text('Arquivado'), findsOneWidget); // etiqueta
  });

  testWidgets('card mostra coordenador e quantidade de colaboradores', (tester) async {
    await abrir(tester, coordenadora);
    expect(find.text('Coordenador: Profa. Ana · 1 colaborador'), findsOneWidget);
    expect(find.text('Sem coordenador'), findsOneWidget); // etiqueta do projeto antigo
  });

  testWidgets('coordenadora vê Equipe, Editar e Arquivar no seu projeto', (tester) async {
    await abrir(tester, coordenadora);
    expect(botaoNaLinha('Redação no ENEM', 'Equipe'), findsOneWidget);
    expect(botaoNaLinha('Redação no ENEM', 'Editar'), findsOneWidget);
    expect(botaoNaLinha('Redação no ENEM', 'Arquivar'), findsOneWidget);
    // Projeto antigo sem coordenador: só o admin gerencia
    expect(botaoNaLinha('Projeto Antigo', 'Editar'), findsNothing);
  });

  testWidgets('colaborador não gerencia o projeto', (tester) async {
    await abrir(tester, colaborador);
    expect(find.byTooltip('Editar'), findsNothing);
    expect(find.byTooltip('Equipe'), findsNothing);
    expect(find.byTooltip('Arquivar'), findsNothing);
  });

  testWidgets('projeto arquivado: só Desarquivar', (tester) async {
    await abrir(tester, coordenadora);
    await tester.tap(find.text('Arquivados (1)'));
    await tester.pumpAndSettle();
    expect(botaoNaLinha('Robótica 2025', 'Desarquivar'), findsOneWidget);
    expect(botaoNaLinha('Robótica 2025', 'Editar'), findsNothing);
    expect(botaoNaLinha('Robótica 2025', 'Equipe'), findsNothing);
  });

  testWidgets('admin gerencia todos, inclusive o projeto sem coordenador', (tester) async {
    await abrir(tester, admin);
    expect(botaoNaLinha('Redação no ENEM', 'Editar'), findsOneWidget);
    expect(botaoNaLinha('Projeto Antigo', 'Editar'), findsOneWidget);
    expect(botaoNaLinha('Projeto Antigo', 'Equipe'), findsOneWidget);
  });

  testWidgets('filtro "Sem coordenador" mostra só os projetos antigos', (tester) async {
    await abrir(tester, admin);
    await tester.tap(find.text('Sem coordenador (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Projeto Antigo'), findsOneWidget);
    expect(find.text('Redação no ENEM'), findsNothing);
  });

  testWidgets('"Meus projetos" só aparece para professor e filtra pela equipe', (tester) async {
    await abrir(tester, colaborador);
    await tester.tap(find.text('Meus projetos'));
    await tester.pumpAndSettle();
    expect(find.text('Redação no ENEM'), findsOneWidget);
    expect(find.text('Projeto Antigo'), findsNothing);
  });

  testWidgets('admin não vê o filtro "Meus projetos"', (tester) async {
    await abrir(tester, admin);
    expect(find.text('Meus projetos'), findsNothing);
  });

  group('Filtros em duas linhas (D6, P10)', () {
    testWidgets('"Situação" virou lista e os atalhos ficam em "Mostrar só:"', (tester) async {
      await abrir(tester, admin);
      expect(find.widgetWithText(DropdownButtonFormField<String?>, 'Situação'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('Mostrar só:'), findsOneWidget);
      expect(find.text('Arquivados (1)'), findsOneWidget);
    });

    testWidgets('a lista "Situação" filtra como antes', (tester) async {
      await abrir(tester, admin);
      await tester.tap(find.text('Arquivados (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Robótica 2025'), findsOneWidget); // concluído e arquivado

      await tester.tap(find.widgetWithText(DropdownButtonFormField<String?>, 'Situação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Em andamento').last);
      await tester.pumpAndSettle();
      expect(find.text('Robótica 2025'), findsNothing);
    });
  });

  group('Celular: ações no menu "⋮" (R2, P09)', () {
    const celular = Size(390, 1800);

    testWidgets('coordenadora: menu com Equipe, Editar e Arquivar escritos', (tester) async {
      await abrir(tester, coordenadora, tamanho: celular);
      expect(find.byTooltip('Editar'), findsNothing); // sem os ícones soltos na linha
      await tester.tap(find.byTooltip('Ações do projeto Redação no ENEM'));
      await tester.pumpAndSettle();
      expect(find.text('Equipe'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Arquivar'), findsOneWidget);
    });

    testWidgets('colaborador não tem ações de gestão no projeto', (tester) async {
      await abrir(tester, colaborador, tamanho: celular);
      expect(find.byTooltip('Ações do projeto Redação no ENEM'), findsNothing);
      expect(find.text('Arquivar'), findsNothing);
    });
  });
}
