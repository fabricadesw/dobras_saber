// T3 — Testes de widget: catálogo público (tela inicial).
// Filtro por projeto (RF-VIS-02), tipo, busca e contador. Rodam sem API:  flutter test test/widget
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/views/home_screen.dart';

import 'apoio/api_falsa.dart';

const ensino = {'id': 1, 'nome': 'Ensino'};
const pesquisa = {'id': 2, 'nome': 'Pesquisa'};

Map<String, dynamic> projetoRedacao = {
  'id': 7,
  'nome': 'Redação no ENEM',
  'categoria': ensino,
  'area_caminho': [
    {'codigo': '80000002', 'nome': 'Linguística, Letras e Artes', 'nivel': 1},
    {'codigo': '80100007', 'nome': 'Linguística', 'nivel': 2},
  ],
  'classificacao_completa': true,
};

Map<String, dynamic> projetoRobotica = {
  'id': 8,
  'nome': 'Robótica Educacional',
  'categoria': pesquisa,
  'area_caminho': [
    {'codigo': '10000003', 'nome': 'Ciências Exatas e da Terra', 'nivel': 1},
    {'codigo': '10300007', 'nome': 'Ciência da Computação', 'nivel': 2},
  ],
  'classificacao_completa': true,
};

const nomesTipoProduto = {'manual': 'Manual', 'jogo_educativo': 'Jogo educativo', 'aplicativo': 'Aplicativo para computador'};

Map<String, dynamic> aprovada(int id, String titulo, Map<String, dynamic> projeto, Map<String, dynamic> tipo,
        {String? tipoProduto, String conteudo = 'Conteúdo', String? instrucoes}) =>
    {
      'tipo_produto': tipoProduto,
      'tipo_produto_nome': nomesTipoProduto[tipoProduto],
      'id': id,
      'titulo': titulo,
      'resumo': 'Resumo da publicação $id',
      'conteudo': conteudo,
      'instrucoes_uso': instrucoes,
      'status': 'aprovado',
      'data_criacao': '2026-11-09T10:00:00',
      'autor': alunoAutor.json,
      'categoria': tipo,
      'projeto': projeto,
      'produtos': [],
    };

final catalogo = [
  aprovada(1, 'Redações Perfeitas', projetoRedacao, ensino, tipoProduto: 'manual',
      conteudo: 'Coletânea com dez redações nota mil comentadas.'),
  aprovada(2, 'Guia de Coesão Textual', projetoRedacao, ensino, tipoProduto: 'manual'),
  aprovada(3, 'Robô Seguidor de Linha', projetoRobotica, pesquisa, tipoProduto: 'jogo_educativo',
      instrucoes: 'Montar em grupos de quatro estudantes, com supervisão.'),
  aprovada(4, 'Sensores com Arduino', projetoRobotica, pesquisa), // antiga: tipo pendente
];

Future<void> abrirCatalogo(WidgetTester tester) async {
  final auth = await entrarComo(tester, null); // visitante
  await montarTela(
    tester,
    tela: const HomeScreen(),
    auth: auth,
    rotas: {
      '/publicacoes/': catalogo,
      '/categorias/': [ensino, pesquisa],
    },
  );
}

/// Item clicável da barra lateral (os cards não usam InkWell com esses textos).
Finder itemLateral(String rotulo) => find.widgetWithText(InkWell, rotulo);

void mostraSo(List<String> visiveis) {
  for (final p in catalogo) {
    final titulo = p['titulo'] as String;
    expect(find.text(titulo), visiveis.contains(titulo) ? findsOneWidget : findsNothing, reason: titulo);
  }
}

void main() {
  testWidgets('mostra todas as aprovadas e o contador', (tester) async {
    await abrirCatalogo(tester);
    mostraSo(['Redações Perfeitas', 'Guia de Coesão Textual', 'Robô Seguidor de Linha', 'Sensores com Arduino']);
    expect(find.text('4 produtos'), findsOneWidget);
  });

  testWidgets('seção PROJETO lista os projetos com a contagem', (tester) async {
    await abrirCatalogo(tester);
    expect(find.text('PROJETO'), findsOneWidget);
    expect(itemLateral('Redação no ENEM'), findsOneWidget);
    expect(itemLateral('Robótica Educacional'), findsOneWidget);
    expect(find.descendant(of: itemLateral('Robótica Educacional'), matching: find.text('2')), findsOneWidget);
  });

  testWidgets('clicar num projeto filtra, mostra o aviso e "N de M"', (tester) async {
    await abrirCatalogo(tester);
    await tester.tap(itemLateral('Robótica Educacional'));
    await tester.pumpAndSettle();

    mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']);
    expect(find.text('Projeto: Robótica Educacional'), findsOneWidget);
    expect(find.text('2 de 4 produtos'), findsOneWidget);
  });

  testWidgets('o ✕ do aviso remove o filtro de projeto', (tester) async {
    await abrirCatalogo(tester);
    await tester.tap(itemLateral('Robótica Educacional'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remover filtro de projeto'));
    await tester.pumpAndSettle();
    expect(find.text('Projeto: Robótica Educacional'), findsNothing);
    expect(find.text('4 produtos'), findsOneWidget);
  });

  testWidgets('clicar de novo no mesmo projeto também desfaz', (tester) async {
    await abrirCatalogo(tester);
    await tester.tap(itemLateral('Redação no ENEM'));
    await tester.pumpAndSettle();
    expect(find.text('2 de 4 produtos'), findsOneWidget);

    await tester.tap(itemLateral('Redação no ENEM'));
    await tester.pumpAndSettle();
    expect(find.text('4 produtos'), findsOneWidget);
  });

  testWidgets('filtro de Tipo funciona e combina com o de projeto', (tester) async {
    await abrirCatalogo(tester);
    await tester.tap(itemLateral('Pesquisa'));
    await tester.pumpAndSettle();
    mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']);

    // Combina com o projeto: Pesquisa + Robótica (de Pesquisa) = as mesmas duas.
    // (R9d: com Pesquisa marcado, projetos de Ensino nem aparecem mais na lista.)
    await tester.tap(itemLateral('Robótica Educacional'));
    await tester.pumpAndSettle();
    mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']);
    expect(find.text('2 de 4 produtos'), findsOneWidget);
  });

  testWidgets('a busca encontra pelo nome do projeto', (tester) async {
    await abrirCatalogo(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Buscar por título, resumo ou conteúdo...'), 'robótica');
    await tester.pumpAndSettle();
    mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']);
  });

  testWidgets('a busca também encontra pela área do conhecimento', (tester) async {
    await abrirCatalogo(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Buscar por título, resumo ou conteúdo...'), 'linguística');
    await tester.pumpAndSettle();
    mostraSo(['Redações Perfeitas', 'Guia de Coesão Textual']);
  });

  testWidgets('seções "TIPO DE PROJETO" e "TIPO DE PRODUTO" na barra lateral', (tester) async {
    await abrirCatalogo(tester);
    expect(find.text('TIPO DE PROJETO'), findsOneWidget);
    expect(find.text('TIPO DE PRODUTO'), findsOneWidget);
    expect(find.text('TIPO'), findsNothing);
    // Só os tipos que têm publicações, com a contagem; a antiga (sem tipo) não entra
    expect(find.descendant(of: itemLateral('Manual'), matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: itemLateral('Jogo educativo'), matching: find.text('1')), findsOneWidget);
    expect(itemLateral('Aplicativo para computador'), findsNothing);
  });

  testWidgets('filtro por tipo de produto (RF-VIS-02)', (tester) async {
    await abrirCatalogo(tester);
    await tester.tap(itemLateral('Manual'));
    await tester.pumpAndSettle();
    mostraSo(['Redações Perfeitas', 'Guia de Coesão Textual']);
    expect(find.text('2 de 4 produtos'), findsOneWidget);

    // R9d: com Manual marcado, só o projeto que tem manuais continua na lista
    expect(itemLateral('Redação no ENEM'), findsOneWidget);
    expect(itemLateral('Robótica Educacional'), findsNothing);

    // "Todos os tipos" desfaz
    await tester.tap(itemLateral('Todos os tipos'));
    await tester.pumpAndSettle();
    mostraSo(['Redações Perfeitas', 'Guia de Coesão Textual', 'Robô Seguidor de Linha', 'Sensores com Arduino']);
  });

  testWidgets('card mostra a etiqueta do tipo de produto', (tester) async {
    await abrirCatalogo(tester);
    // "Manual": item da barra lateral + 2 etiquetas nos cards
    expect(find.text('Manual'), findsNWidgets(3));
  });

  testWidgets('a busca encontra pelo nome do tipo de produto', (tester) async {
    await abrirCatalogo(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Buscar por título, resumo ou conteúdo...'), 'jogo educativo');
    await tester.pumpAndSettle();
    mostraSo(['Robô Seguidor de Linha']);
  });

  group('Busca completa e sem acentos (R9a)', () {
    Finder campoBusca() => find.widgetWithText(TextField, 'Buscar por título, resumo ou conteúdo...');

    testWidgets('encontra por uma palavra que só existe no conteúdo', (tester) async {
      await abrirCatalogo(tester);
      await tester.enterText(campoBusca(), 'coletânea');
      await tester.pumpAndSettle();
      mostraSo(['Redações Perfeitas']);
    });

    testWidgets('encontra pelas instruções de uso', (tester) async {
      await abrirCatalogo(tester);
      await tester.enterText(campoBusca(), 'supervisão');
      await tester.pumpAndSettle();
      mostraSo(['Robô Seguidor de Linha']);
    });

    testWidgets('ignora acentos e maiúsculas nos dois lados', (tester) async {
      await abrirCatalogo(tester);
      await tester.enterText(campoBusca(), 'COESAO');
      await tester.pumpAndSettle();
      mostraSo(['Guia de Coesão Textual']);

      await tester.enterText(campoBusca(), 'robotica'); // nome do projeto: "Robótica Educacional"
      await tester.pumpAndSettle();
      mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']);

      await tester.enterText(campoBusca(), 'coletânea');
      await tester.pumpAndSettle();
      mostraSo(['Redações Perfeitas']);
    });
  });

  group('Filtros ativos e "Ver tudo" (R9c)', () {
    Finder campoBusca() => find.widgetWithText(TextField, 'Buscar por título, resumo ou conteúdo...');

    testWidgets('sem filtro, nada de faixa nem de "Ver todos"', (tester) async {
      await abrirCatalogo(tester);
      expect(find.text('Limpar tudo'), findsNothing);
      expect(find.text('Ver todos'), findsNothing);
      expect(find.text('Limpar'), findsNothing); // botão da barra lateral
    });

    testWidgets('a faixa mostra cada filtro e a busca; "Limpar tudo" volta ao catálogo completo', (tester) async {
      await abrirCatalogo(tester);
      await tester.tap(itemLateral('Pesquisa'));
      await tester.pumpAndSettle();
      await tester.enterText(campoBusca(), 'seguidor');
      await tester.pumpAndSettle();

      expect(find.widgetWithText(InputChip, 'Pesquisa'), findsOneWidget);
      expect(find.widgetWithText(InputChip, 'Busca: "seguidor"'), findsOneWidget);
      expect(find.text('1 de 4 produtos'), findsOneWidget);

      await tester.tap(find.text('Limpar tudo'));
      await tester.pumpAndSettle();
      expect(find.text('4 produtos'), findsOneWidget);
      expect(find.text('Limpar tudo'), findsNothing);
      expect(tester.widget<TextField>(campoBusca()).controller!.text, isEmpty); // a busca também foi apagada
    });

    testWidgets('o ✕ da etiqueta da busca apaga só a busca', (tester) async {
      await abrirCatalogo(tester);
      await tester.tap(itemLateral('Pesquisa'));
      await tester.pumpAndSettle();
      await tester.enterText(campoBusca(), 'arduino');
      await tester.pumpAndSettle();
      mostraSo(['Sensores com Arduino']);

      await tester.tap(find.byTooltip('Remover a busca'));
      await tester.pumpAndSettle();
      mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']); // o filtro Pesquisa continua
      expect(find.widgetWithText(InputChip, 'Pesquisa'), findsOneWidget);
    });

    testWidgets('nenhum resultado: botão "Limpar filtros e ver todos os produtos"', (tester) async {
      await abrirCatalogo(tester);
      // Projeto de Ensino + tipo Pesquisa = nada (a seção Tipo de projeto mantém todas as opções)
      await tester.tap(itemLateral('Redação no ENEM'));
      await tester.pumpAndSettle();
      await tester.tap(itemLateral('Pesquisa'));
      await tester.pumpAndSettle();
      expect(find.text('0 de 4 produtos'), findsOneWidget);

      await tester.tap(find.text('Limpar filtros e ver todos os produtos'));
      await tester.pumpAndSettle();
      expect(find.text('4 produtos'), findsOneWidget);
    });

    testWidgets('"Ver todos" no contador e "Limpar" na barra lateral', (tester) async {
      await abrirCatalogo(tester);
      await tester.tap(itemLateral('Manual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('4 produtos'), findsOneWidget);

      await tester.tap(itemLateral('Robótica Educacional'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Limpar'));
      await tester.pumpAndSettle();
      expect(find.text('4 produtos'), findsOneWidget);
    });

    testWidgets('clicar no logo ou no nome volta ao catálogo completo', (tester) async {
      await abrirCatalogo(tester);
      await tester.enterText(campoBusca(), 'coesão');
      await tester.pumpAndSettle();
      expect(find.text('1 de 4 produtos'), findsOneWidget);

      await tester.tap(find.byTooltip('Ver todo o catálogo'));
      await tester.pumpAndSettle();
      expect(find.text('4 produtos'), findsOneWidget);
    });
  });

  group('Filtros dependentes (R9d)', () {
    Finder contagem(String item, String n) => find.descendant(of: itemLateral(item), matching: find.text(n));

    testWidgets('marcar Pesquisa restringe projetos e tipos de produto', (tester) async {
      await abrirCatalogo(tester);
      await tester.tap(itemLateral('Pesquisa'));
      await tester.pumpAndSettle();
      expect(itemLateral('Redação no ENEM'), findsNothing); // projeto de Ensino
      expect(contagem('Robótica Educacional', '2'), findsOneWidget);
      expect(itemLateral('Manual'), findsNothing); // só existe em Ensino
      expect(contagem('Jogo educativo', '1'), findsOneWidget);
      expect(itemLateral('Linguística, Letras e Artes'), findsNothing);
    });

    testWidgets('os números da barra lateral respeitam a busca', (tester) async {
      await abrirCatalogo(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Buscar por título, resumo ou conteúdo...'), 'arduino');
      await tester.pumpAndSettle();
      expect(contagem('Robótica Educacional', '1'), findsOneWidget);
      expect(contagem('Pesquisa', '1'), findsOneWidget);
      expect(contagem('Ensino', '0'), findsOneWidget);
      expect(itemLateral('Redação no ENEM'), findsNothing);
    });

    testWidgets('a seção escolhida mantém as alternativas: troca direto de Ensino para Pesquisa', (tester) async {
      await abrirCatalogo(tester);
      await tester.tap(itemLateral('Ensino'));
      await tester.pumpAndSettle();
      expect(contagem('Pesquisa', '2'), findsOneWidget); // continua listado, com o número de Pesquisa

      await tester.tap(itemLateral('Pesquisa'));
      await tester.pumpAndSettle();
      mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']);
    });

    testWidgets('o item escolhido nunca some: aparece com 0 e pode ser desmarcado', (tester) async {
      await abrirCatalogo(tester);
      await tester.tap(itemLateral('Manual'));
      await tester.pumpAndSettle();
      await tester.tap(itemLateral('Pesquisa')); // Manual + Pesquisa = nada
      await tester.pumpAndSettle();
      expect(find.text('0 de 4 produtos'), findsOneWidget);
      expect(contagem('Manual', '0'), findsOneWidget);

      // Desmarca pela barra lateral (o item com a contagem; a etiqueta da faixa também diz "Manual")
      await tester.tap(find.ancestor(of: contagem('Manual', '0'), matching: find.byType(InkWell)).first);
      await tester.pumpAndSettle();
      mostraSo(['Robô Seguidor de Linha', 'Sensores com Arduino']);
    });
  });

  group('Card clicável (D6, P12)', () {
    testWidgets('sem o botão "Acessar material"; cada card tem "Ver detalhes"', (tester) async {
      await abrirCatalogo(tester);
      expect(find.text('Acessar material'), findsNothing);
      expect(find.text('Ver detalhes →'), findsNWidgets(4));
    });

    testWidgets('clicar no card abre o detalhe da publicação', (tester) async {
      await abrirCatalogo(tester);
      final detalhe = {...catalogo.first, 'conteudo': 'Texto completo da redação'};
      await http.runWithClient(() async {
        await tester.tap(find.text('Redações Perfeitas'));
        await tester.pumpAndSettle();
      }, () => apiFalsa({'/publicacoes/1': detalhe, '/publicacoes/': catalogo}));
      expect(find.text('Resumo e conteúdo'), findsOneWidget);
      expect(find.text('Texto completo da redação'), findsOneWidget);
    });
  });

  group('Harmonia dos cards (D7)', () {
    testWidgets('rodapé com só o nome do projeto (sem "Projeto Projeto…") e autor pelo primeiro nome', (tester) async {
      await abrirCatalogo(tester);
      expect(find.textContaining('Projeto Redação'), findsNothing);
      expect(find.text('Aluno · 2026'), findsNWidgets(4));
      expect(find.text('Aluno B'), findsNothing);
    });
  });
}
