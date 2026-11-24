// T2 — Testes de widget: tela de detalhe da publicação.
// Conferem quais ações aparecem para cada perfil e situação (RN-04, RN-06, RN-07,
// equipe do projeto, congelamento). Rodam sem API:  flutter test test/widget
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/views/publicacoes/publicacao_detail_screen.dart';

import 'apoio/api_falsa.dart';

/// JSON de GET /publicacoes/3 na situação desejada.
Map<String, dynamic> publicacao({
  String status = 'aprovado',
  bool comCoordenador = true,
  bool projetoArquivado = false,
  String? parecer,
  String? motivo,
  String? instrucoes,
  List<Map<String, dynamic>> arquivos = const [],
}) =>
    {
      'id': 3,
      'titulo': 'Redações Perfeitas',
      'resumo': 'Um compilado de redações.',
      'conteudo': 'Texto da publicação',
      'instrucoes_uso': instrucoes,
      'tipo_produto': 'jogo_educativo',
      'tipo_produto_nome': 'Jogo educativo',
      'status': status,
      'parecer_professor': parecer,
      'motivo_arquivamento': motivo,
      'data_criacao': '2026-11-09T10:00:00',
      'autor': alunoAutor.json,
      'categoria': {'id': 1, 'nome': 'Ensino'},
      'projeto': {
        'id': 7,
        'nome': 'Redação no ENEM',
        'status': 'em_andamento',
        'coordenador': comCoordenador ? coordenadora.resumo : null,
        'colaboradores': comCoordenador ? [colaborador.resumo] : [],
        'arquivado': projetoArquivado,
      },
      'produtos': arquivos,
    };

Future<void> abrir(WidgetTester tester, Pessoa? quem, Map<String, dynamic> pub) async {
  final auth = await entrarComo(tester, quem);
  await montarTela(
    tester,
    tela: const PublicacaoDetailScreen(publicacaoId: 3),
    auth: auth,
    rotas: {'/publicacoes/3': pub},
  );
}

// Textos dos botões na tela
final editar = find.text('Editar');
final excluir = find.text('Excluir');
final submeter = find.text('Enviar para avaliação');
final refazer = find.text('Refazer');
final aprovar = find.text('Aprovar');
final devolver = find.text('Devolver');
final arquivar = find.text('Arquivar (tirar do catálogo)');
final desarquivar = find.text('Desarquivar (voltar ao catálogo)');

void main() {
  group('Aluno autor', () {
    testWidgets('rascunho: Editar, Excluir e Submeter', (tester) async {
      await abrir(tester, alunoAutor, publicacao(status: 'rascunho'));
      expect(find.text('Redações Perfeitas'), findsWidgets);
      expect(editar, findsOneWidget);
      expect(excluir, findsOneWidget);
      expect(submeter, findsOneWidget);
      expect(aprovar, findsNothing);
      expect(arquivar, findsNothing);
    });

    testWidgets('enviada para avaliação: sem Editar, Excluir nem Submeter', (tester) async {
      await abrir(tester, alunoAutor, publicacao(status: 'submetido'));
      expect(editar, findsNothing);
      expect(excluir, findsNothing);
      expect(submeter, findsNothing);
    });

    testWidgets('devolvida: Refazer e parecer do professor (RN-04)', (tester) async {
      await abrir(tester, alunoAutor, publicacao(status: 'em_correcao', parecer: 'Revise a introdução.'));
      expect(refazer, findsOneWidget);
      expect(find.text('Parecer do professor:'), findsOneWidget);
      expect(find.text('Revise a introdução.'), findsOneWidget);
      expect(editar, findsOneWidget);
      expect(excluir, findsOneWidget);
    });

    testWidgets('aprovada: o aluno não exclui nem arquiva', (tester) async {
      await abrir(tester, alunoAutor, publicacao());
      expect(editar, findsNothing);
      expect(excluir, findsNothing);
      expect(arquivar, findsNothing);
    });
  });

  group('Visitante e outros estudantes', () {
    testWidgets('visitante vê o conteúdo, sem nenhuma ação', (tester) async {
      await abrir(tester, null, publicacao());
      expect(find.text('Texto da publicação'), findsOneWidget);
      for (final botao in [editar, excluir, submeter, aprovar, devolver, arquivar]) {
        expect(botao, findsNothing);
      }
    });

    testWidgets('outro estudante não edita uma publicação que não é dele', (tester) async {
      await abrir(tester, outroAluno, publicacao(status: 'rascunho'));
      expect(editar, findsNothing);
      expect(excluir, findsNothing);
      expect(submeter, findsNothing);
    });
  });

  group('Professores (equipe do projeto)', () {
    testWidgets('coordenadora: Aprovar e Devolver na enviada', (tester) async {
      await abrir(tester, coordenadora, publicacao(status: 'submetido'));
      expect(aprovar, findsOneWidget);
      expect(devolver, findsOneWidget);
      expect(editar, findsOneWidget);
    });

    testWidgets('colaborador também avalia', (tester) async {
      await abrir(tester, colaborador, publicacao(status: 'submetido'));
      expect(aprovar, findsOneWidget);
      expect(devolver, findsOneWidget);
    });

    testWidgets('professor de fora da equipe: nenhuma ação', (tester) async {
      await abrir(tester, profDeFora, publicacao(status: 'submetido'));
      expect(aprovar, findsNothing);
      expect(devolver, findsNothing);
      expect(editar, findsNothing);
      expect(excluir, findsNothing);
    });

    testWidgets('transição: projeto sem coordenador aceita qualquer professor', (tester) async {
      await abrir(tester, profDeFora, publicacao(status: 'submetido', comCoordenador: false));
      expect(aprovar, findsOneWidget);
      expect(devolver, findsOneWidget);
    });

    testWidgets('aprovada: professor da equipe vê Arquivar (RN-06)', (tester) async {
      await abrir(tester, coordenadora, publicacao());
      expect(arquivar, findsOneWidget);
      expect(desarquivar, findsNothing);
    });
  });

  group('Administrador', () {
    testWidgets('não avalia (RN-07), mas edita, exclui e arquiva', (tester) async {
      await abrir(tester, admin, publicacao(status: 'submetido'));
      expect(aprovar, findsNothing);
      expect(devolver, findsNothing);
      expect(editar, findsOneWidget);
      expect(excluir, findsOneWidget);
    });

    testWidgets('arquivar exige motivo: botão só habilita depois de escrever', (tester) async {
      await abrir(tester, admin, publicacao());
      await tester.ensureVisible(arquivar);
      await tester.tap(arquivar);
      await tester.pumpAndSettle();

      expect(find.text('Arquivar publicação'), findsOneWidget);
      // Botão "Arquivar" da caixa (ElevatedButton.icon pode ser uma subclasse, por isso o predicado)
      final confirmar = find.ancestor(
        of: find.text('Arquivar'),
        matching: find.byWidgetPredicate((w) => w is ElevatedButton),
      );
      expect(tester.widget<ElevatedButton>(confirmar).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Conteúdo desatualizado');
      await tester.pump();
      expect(tester.widget<ElevatedButton>(confirmar).onPressed, isNotNull);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Arquivar publicação'), findsNothing);
    });

    testWidgets('excluir pede confirmação de exclusão definitiva', (tester) async {
      await abrir(tester, admin, publicacao());
      await tester.ensureVisible(excluir);
      await tester.tap(excluir);
      await tester.pumpAndSettle();
      expect(find.text('Excluir publicação'), findsOneWidget);
      expect(find.textContaining('não pode ser desfeita'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir publicação'), findsNothing);
    });
  });

  testWidgets('mostra a etiqueta do tipo de produto (RN-14)', (tester) async {
    await abrir(tester, null, publicacao());
    expect(find.text('Jogo educativo'), findsOneWidget);
  });

  group('Instruções de uso (D5 do alinhamento)', () {
    testWidgets('aparecem na aba própria quando preenchidas', (tester) async {
      await abrir(tester, null, publicacao(instrucoes: 'Aplicar em 2 aulas com o 1º ano.'));
      expect(find.text('Aplicar em 2 aulas com o 1º ano.'), findsNothing); // aba ainda fechada
      await tester.tap(find.text('Instruções de uso'));
      await tester.pumpAndSettle();
      expect(find.text('Aplicar em 2 aulas com o 1º ano.'), findsOneWidget);
    });

    testWidgets('aba vazia avisa que não há instruções', (tester) async {
      await abrir(tester, null, publicacao());
      await tester.tap(find.text('Instruções de uso'));
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma instrução cadastrada.'), findsOneWidget);
    });
  });

  group('Detalhe em abas (D5 do design)', () {
    testWidgets('três abas; a primeira mostra resumo e conteúdo', (tester) async {
      await abrir(tester, null, publicacao());
      expect(find.text('Resumo e conteúdo'), findsOneWidget);
      expect(find.text('Instruções de uso'), findsOneWidget);
      expect(find.text('Arquivos (0)'), findsOneWidget);
      expect(find.text('Um compilado de redações.'), findsOneWidget);
      expect(find.text('Texto da publicação'), findsOneWidget);
    });

    testWidgets('aba Arquivos conta os anexos e oferece Abrir / baixar', (tester) async {
      await abrir(
        tester,
        null,
        publicacao(arquivos: [
          {'id': 1, 'nome_original': 'jogo.pdf', 'caminho_arquivo': 'u/1.pdf', 'tamanho_bytes': 2048, 'publicacao_id': 3},
          {'id': 2, 'nome_original': 'regras.docx', 'caminho_arquivo': 'u/2.docx', 'tamanho_bytes': 1024, 'publicacao_id': 3},
        ]),
      );
      await tester.tap(find.text('Arquivos (2)'));
      await tester.pumpAndSettle();
      expect(find.text('jogo.pdf'), findsOneWidget);
      expect(find.text('Abrir / baixar'), findsNWidgets(2));
    });

    testWidgets('visitante vê só o primeiro nome do autor, sem o e-mail (LGPD)', (tester) async {
      await abrir(tester, null, publicacao());
      expect(find.text('Aluno'), findsOneWidget);
      expect(find.text('Aluno B'), findsNothing);
      expect(find.textContaining('alunoB@ifrs.edu.br'), findsNothing);
    });

    testWidgets('usuário logado vê o e-mail do autor', (tester) async {
      await abrir(tester, coordenadora, publicacao());
      expect(find.textContaining('alunoB@ifrs.edu.br'), findsOneWidget);
    });
  });

  group('Autorização de divulgação (RN-08)', () {
    // Meio-dia UTC: a data local é a mesma em qualquer fuso do Brasil
    final arquivos = [
      {'id': 1, 'nome_original': 'jogo.pdf', 'caminho_arquivo': 'u/1.pdf', 'tamanho_bytes': 2048, 'publicacao_id': 3,
       'autorizacao_divulgacao_em': '2026-11-18T15:00:00'},
      // enviado antes da regra: sem data
      {'id': 2, 'nome_original': 'antigo.pdf', 'caminho_arquivo': 'u/2.pdf', 'tamanho_bytes': 1024, 'publicacao_id': 3,
       'autorizacao_divulgacao_em': null},
    ];

    testWidgets('usuário logado vê a data do aceite (e nada nos arquivos antigos)', (tester) async {
      await abrir(tester, coordenadora, publicacao(arquivos: arquivos));
      await tester.tap(find.text('Arquivos (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Autorização de divulgação aceita em 18/11/2026'), findsOneWidget);
    });

    testWidgets('visitante não vê a data do aceite', (tester) async {
      await abrir(tester, null, publicacao(arquivos: arquivos));
      await tester.tap(find.text('Arquivos (2)'));
      await tester.pumpAndSettle();
      expect(find.text('jogo.pdf'), findsOneWidget);
      expect(find.textContaining('Autorização de divulgação'), findsNothing);
    });
  });

  group('Congelamento', () {
    testWidgets('publicação arquivada: motivo, Desarquivar e nada de Editar/Excluir', (tester) async {
      await abrir(tester, coordenadora, publicacao(status: 'arquivado', motivo: 'Conteúdo desatualizado'));
      expect(find.text('Publicação arquivada — fora do catálogo público'), findsOneWidget);
      expect(find.text('Motivo: Conteúdo desatualizado'), findsOneWidget);
      expect(desarquivar, findsOneWidget);
      expect(arquivar, findsNothing);
      expect(editar, findsNothing);
      expect(excluir, findsNothing);
    });

    testWidgets('projeto arquivado: aviso de congelada e nenhuma ação, nem do admin', (tester) async {
      await abrir(tester, admin, publicacao(projetoArquivado: true));
      expect(find.textContaining('Projeto arquivado: esta publicação está congelada'), findsOneWidget);
      expect(editar, findsNothing);
      expect(excluir, findsNothing);
      expect(arquivar, findsNothing);
    });
  });
}
