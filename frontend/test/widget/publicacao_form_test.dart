// T3 — Testes de widget: formulário de nova/editar publicação.
// Projeto obrigatório (RN-01), lista de projetos, Salvar x Enviar. Rodam sem API:  flutter test test/widget
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/models/publicacao.dart';
import 'package:frontend/views/publicacoes/publicacao_form_screen.dart';

import 'apoio/api_falsa.dart';

Map<String, dynamic> projeto(int id, String nome, {String status = 'em_andamento', bool completo = true}) => {
      'id': id,
      'nome': nome,
      'status': status,
      'categoria_id': 1,
      'categoria': {'id': 1, 'nome': 'Ensino'},
      'area_caminho': [
        {'codigo': '80000002', 'nome': 'Linguística, Letras e Artes', 'nivel': 1},
      ],
      'classificacao_completa': completo,
      'coordenador': coordenadora.resumo,
      'colaboradores': [],
    };

final projetosDaApi = [
  projeto(7, 'Redação no ENEM'),
  projeto(8, 'Projeto Concluído', status: 'concluido'),
  projeto(9, 'Projeto Sem Classificação', completo: false),
];

final tiposProduto = [
  {'codigo': 'manual', 'nome': 'Manual', 'definicao': 'Inclui cartilhas, livrete ou libreto, fascículos, cadernos.'},
  {'codigo': 'jogo_educativo', 'nome': 'Jogo educativo', 'definicao': 'Jogos educativos criados ou produzidos pelas IES.'},
  {'codigo': 'outros', 'nome': 'Outros', 'definicao': 'Outras publicações e produtos acadêmicos.'},
];

Map<String, Object> rotas() => {
      '/projetos/': projetosDaApi,
      '/tipos-produto/': tiposProduto,
      '/categorias/': [
        {'id': 1, 'nome': 'Ensino'},
      ],
    };

Publicacao publicacaoExistente({String status = 'rascunho', String? tipo = 'manual'}) => Publicacao.fromJson({
      'tipo_produto': tipo,
      'id': 3,
      'titulo': 'Redações Perfeitas',
      'resumo': 'Resumo',
      'conteudo': 'Texto',
      'instrucoes_uso': 'Imprimir a folha de atividades.',
      'status': status,
      'data_criacao': '2026-11-09T10:00:00',
      'autor': alunoAutor.json,
      'projeto': projeto(7, 'Redação no ENEM'),
      'produtos': [],
    });

Future<void> abrirForm(WidgetTester tester, Pessoa quem, {Publicacao? publicacao}) async {
  final auth = await entrarComo(tester, quem);
  await montarTela(
    tester,
    tela: PublicacaoFormScreen(publicacao: publicacao),
    auth: auth,
    rotas: rotas(),
  );
}

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  group('Nova publicação', () {
    testWidgets('título "Nova publicação" com Salvar rascunho e Enviar', (tester) async {
      await abrirForm(tester, alunoAutor);
      expect(find.text('Nova publicação'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Instruções de uso (opcional)'), findsOneWidget);
      expect(find.text('Salvar rascunho'), findsOneWidget);
      expect(find.text('Enviar para avaliação'), findsOneWidget);
    });

    testWidgets('só lista projetos classificados e em andamento', (tester) async {
      await abrirForm(tester, alunoAutor);
      expect(find.text('Redação no ENEM'), findsOneWidget);
      expect(find.text('Projeto Concluído'), findsNothing);
      expect(find.text('Projeto Sem Classificação'), findsNothing);
      expect(find.text('1 projeto encontrado'), findsOneWidget);
    });

    testWidgets('salvar sem projeto mostra "Escolha o projeto" (RN-01)', (tester) async {
      await abrirForm(tester, alunoAutor);
      await tester.enterText(find.widgetWithText(TextFormField, 'Título *'), 'Minha publicação');
      await tester.enterText(find.widgetWithText(TextFormField, 'Conteúdo *'), 'Texto');
      await tocar(tester, find.text('Salvar rascunho'));
      expect(find.text('Escolha o projeto da publicação.'), findsOneWidget);
      // Continua na tela (nada foi gravado)
      expect(find.text('Nova publicação'), findsOneWidget);
    });

    testWidgets('tipo de produto é obrigatório e mostra a definição ao escolher', (tester) async {
      await abrirForm(tester, alunoAutor);
      expect(find.widgetWithText(DropdownButtonFormField<String>, 'Tipo de produto *'), findsOneWidget);

      await tocar(tester, find.text('Salvar rascunho'));
      expect(find.text('Escolha o tipo de produto'), findsOneWidget);

      await tocar(tester, find.widgetWithText(DropdownButtonFormField<String>, 'Tipo de produto *'));
      await tester.tap(find.text('Jogo educativo').last);
      await tester.pumpAndSettle();
      expect(find.text('Jogos educativos criados ou produzidos pelas IES.'), findsOneWidget);
    });

    testWidgets('escolher o projeto mostra o tipo e o botão Trocar', (tester) async {
      await abrirForm(tester, alunoAutor);
      await tocar(tester, find.text('Escolher'));
      expect(find.text('Tipo: Ensino'), findsOneWidget);
      expect(find.text('Trocar'), findsOneWidget);
      expect(find.text('Escolher'), findsNothing);

      await tocar(tester, find.text('Trocar'));
      expect(find.text('Escolher'), findsOneWidget);
    });
  });

  group('Editar publicação', () {
    testWidgets('autor em rascunho: "Editar publicação" com Salvar e Enviar', (tester) async {
      await abrirForm(tester, alunoAutor, publicacao: publicacaoExistente());
      expect(find.text('Editar publicação'), findsOneWidget);
      expect(find.text('Salvar rascunho'), findsOneWidget);
      expect(find.text('Enviar para avaliação'), findsOneWidget);
      // O projeto já vem escolhido
      expect(find.text('Trocar'), findsOneWidget);
    });

    testWidgets('tipo de produto vem escolhido, com a definição', (tester) async {
      await abrirForm(tester, alunoAutor, publicacao: publicacaoExistente());
      expect(find.text('Manual'), findsOneWidget);
      expect(find.text('Inclui cartilhas, livrete ou libreto, fascículos, cadernos.'), findsOneWidget);
      expect(find.textContaining('criada antes da classificação'), findsNothing);
    });

    testWidgets('publicação antiga: aviso e tipo obrigatório para salvar (RN-14)', (tester) async {
      await abrirForm(tester, alunoAutor, publicacao: publicacaoExistente(tipo: null));
      expect(find.textContaining('criada antes da classificação por tipo de produto'), findsOneWidget);
      await tocar(tester, find.text('Salvar rascunho'));
      expect(find.text('Escolha o tipo de produto'), findsOneWidget);
      expect(find.text('Editar publicação'), findsOneWidget); // não saiu da tela
    });

    testWidgets('instruções de uso vêm preenchidas no modo edição', (tester) async {
      await abrirForm(tester, alunoAutor, publicacao: publicacaoExistente());
      expect(find.widgetWithText(TextFormField, 'Instruções de uso (opcional)'), findsOneWidget);
      expect(find.text('Imprimir a folha de atividades.'), findsOneWidget);
    });

    testWidgets('Enviar para avaliação pede confirmação ("Revisar mais" cancela)', (tester) async {
      await abrirForm(tester, alunoAutor, publicacao: publicacaoExistente());
      await tocar(tester, find.text('Enviar para avaliação'));
      expect(find.text('Enviar para avaliação?'), findsOneWidget);

      await tocar(tester, find.text('Revisar mais'));
      expect(find.text('Enviar para avaliação?'), findsNothing);
      expect(find.text('Editar publicação'), findsOneWidget);
    });

    testWidgets('professor editando publicação de outra pessoa: só "Salvar alterações"', (tester) async {
      await abrirForm(tester, coordenadora, publicacao: publicacaoExistente(status: 'aprovado'));
      expect(find.text('Salvar alterações'), findsOneWidget);
      expect(find.text('Enviar para avaliação'), findsNothing);
    });

    testWidgets('devolvida: o aluno vê o que o professor pediu', (tester) async {
      final pub = Publicacao.fromJson({
        'id': 3,
        'titulo': 'Redações Perfeitas',
        'conteudo': 'Texto',
        'status': 'em_correcao',
        'parecer_professor': 'Revise a introdução.',
        'data_criacao': '2026-11-09T10:00:00',
        'autor': alunoAutor.json,
        'projeto': projeto(7, 'Redação no ENEM'),
      });
      await abrirForm(tester, alunoAutor, publicacao: pub);
      expect(find.text('O professor pediu estes ajustes:'), findsOneWidget);
      expect(find.text('Revise a introdução.'), findsOneWidget);
    });
  });

  group('Formulário em blocos (D4)', () {
    testWidgets('4 blocos numerados, na ordem do preenchimento', (tester) async {
      await abrirForm(tester, alunoAutor);
      final titulos = ['Vínculo ao projeto *', 'Identificação', 'Conteúdo', 'Arquivos'];
      double? anterior;
      for (final t in titulos) {
        final achado = find.text(t);
        expect(achado, findsOneWidget, reason: t);
        final y = tester.getTopLeft(achado).dy;
        if (anterior != null) expect(y, greaterThan(anterior), reason: '$t fora de ordem');
        anterior = y;
      }
      // cada título é lido pelo leitor de tela com o número da etapa
      final semantica = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('Etapa 2: Identificação')), findsOneWidget);
      semantica.dispose();
    });

    testWidgets('textos de ajuda abaixo dos campos', (tester) async {
      await abrirForm(tester, alunoAutor);
      expect(find.text('Nome claro e descritivo que identifique o trabalho no repositório.'), findsOneWidget);
      expect(find.text('Uma ou duas frases. Aparece no card do catálogo.'), findsOneWidget);
      expect(find.text('O que é o produto, como foi desenvolvido e quais os resultados.'), findsOneWidget);
    });

    testWidgets('área de envio mostra tipos aceitos e limite de tamanho', (tester) async {
      await abrirForm(tester, alunoAutor);
      expect(find.text('Clique para selecionar os arquivos'), findsOneWidget);
      expect(find.textContaining('até 20 MB cada'), findsOneWidget);
      expect(find.text('Anexar arquivo'), findsNothing); // botão antigo substituído
      expect(find.text('Nenhum arquivo anexado.'), findsOneWidget);
    });
  });

  group('Sair com alterações não salvas (P02)', () {
    // O formulário é aberto por cima de outra tela, para existir o "voltar"
    Future<void> abrirPorCima(WidgetTester tester) async {
      final auth = await entrarComo(tester, alunoAutor);
      await montarTela(
        tester,
        tela: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PublicacaoFormScreen()),
                ),
                child: const Text('Abrir formulário'),
              ),
            ),
          ),
        ),
        auth: auth,
        rotas: rotas(),
      );
      // Abre dentro da API falsa, para o formulário carregar projetos e tipos
      await http.runWithClient(() => tocar(tester, find.text('Abrir formulário')), () => apiFalsa(rotas()));
      expect(find.text('Nova publicação'), findsOneWidget);
    }

    testWidgets('sem alterações, voltar sai direto', (tester) async {
      await abrirPorCima(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Descartar alterações?'), findsNothing);
      expect(find.text('Abrir formulário'), findsOneWidget);
    });

    testWidgets('com alterações, pergunta; "Continuar editando" mantém o texto', (tester) async {
      await abrirPorCima(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Título *'), 'Rascunho importante');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Descartar alterações?'), findsOneWidget);

      await tocar(tester, find.text('Continuar editando'));
      expect(find.text('Nova publicação'), findsOneWidget);
      expect(find.text('Rascunho importante'), findsOneWidget);
    });

    testWidgets('"Descartar" sai do formulário', (tester) async {
      await abrirPorCima(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Título *'), 'Vou desistir');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Descartar'));
      expect(find.text('Abrir formulário'), findsOneWidget);
      expect(find.text('Nova publicação'), findsNothing);
    });
  });
}
