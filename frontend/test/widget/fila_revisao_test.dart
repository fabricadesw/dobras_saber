// T3 — Testes de widget: Fila de revisão do professor (GET /publicacoes/pendentes).
// Rodam sem API:  flutter test test/widget
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/views/publicacoes/publicacoes_list_screen.dart';

import 'apoio/api_falsa.dart';

Map<String, dynamic> enviada(int id, String titulo) => {
      'id': id,
      'titulo': titulo,
      'resumo': 'Resumo $id',
      'conteudo': 'Conteúdo',
      'status': 'submetido',
      'data_criacao': '2026-11-09T10:00:00',
      'autor': alunoAutor.json,
      'produtos': [],
    };

Future<void> abrirFila(WidgetTester tester, List<Map<String, dynamic>> pendentes) async {
  final auth = await entrarComo(tester, coordenadora);
  await montarTela(
    tester,
    tela: const PublicacoesListScreen(mostrarAppBar: false, filaRevisao: true),
    auth: auth,
    rotas: {
      // Só a rota da fila responde com estes itens; a lista geral traz outra coisa
      '/publicacoes/pendentes': pendentes,
      '/publicacoes/gestao': [enviada(99, 'Publicação de outro projeto')],
    },
  );
}

void main() {
  testWidgets('usa a rota da fila (só os projetos da equipe)', (tester) async {
    await abrirFila(tester, [enviada(1, 'Redações Perfeitas'), enviada(2, 'Guia de Coesão')]);
    expect(find.text('Redações Perfeitas'), findsOneWidget);
    expect(find.text('Guia de Coesão'), findsOneWidget);
    expect(find.text('Publicação de outro projeto'), findsNothing);
  });

  testWidgets('sem filtros de status, com a explicação da fila', (tester) async {
    await abrirFila(tester, [enviada(1, 'Redações Perfeitas')]);
    expect(find.text('Publicações enviadas para avaliação nos projetos da sua equipe.'), findsOneWidget);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.text('Rascunho'), findsNothing);
    expect(find.text('Em correção'), findsNothing);
  });

  testWidgets('sem o botão "Nova publicação"', (tester) async {
    await abrirFila(tester, [enviada(1, 'Redações Perfeitas')]);
    expect(find.text('Nova publicação'), findsNothing);
  });

  testWidgets('a busca filtra enquanto digita', (tester) async {
    await abrirFila(tester, [enviada(1, 'Redações Perfeitas'), enviada(2, 'Guia de Coesão')]);
    await tester.enterText(find.byType(TextField), 'coesão');
    await tester.pumpAndSettle();
    expect(find.text('Guia de Coesão'), findsOneWidget);
    expect(find.text('Redações Perfeitas'), findsNothing);
  });

  testWidgets('fila vazia mostra a mensagem própria', (tester) async {
    await abrirFila(tester, []);
    expect(find.text('Nenhuma publicação aguardando sua avaliação.'), findsOneWidget);
  });
}
