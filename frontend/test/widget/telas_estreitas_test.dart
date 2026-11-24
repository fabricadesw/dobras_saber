// R3 — Todas as telas num celular estreito (360 px) sem estouro de layout (RNF-02).
// Se algum texto ou linha passar da largura, o Flutter acusa "RenderFlex overflowed" e o teste falha.
// Rodam sem API:  flutter test test/widget/telas_estreitas_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/views/cadastro_screen.dart';
import 'package:frontend/views/home_screen.dart';
import 'package:frontend/views/login_screen.dart';
import 'package:frontend/views/painel/dashboard_screen.dart';
import 'package:frontend/views/painel/painel_screen.dart';
import 'package:frontend/views/painel/projetos_screen.dart';
import 'package:frontend/views/painel/usuarios_screen.dart';
import 'package:frontend/views/publicacoes/publicacao_detail_screen.dart';
import 'package:frontend/views/publicacoes/publicacao_form_screen.dart';
import 'package:frontend/views/publicacoes/publicacoes_list_screen.dart';
import 'package:frontend/views/recuperar_senha_screen.dart';

import 'apoio/api_falsa.dart';
import 'catalogo_test.dart' as cat;
import 'projetos_screen_test.dart' as proj;
import 'publicacao_detail_test.dart' as det;
import 'publicacao_form_test.dart' as form;

/// Celular Android estreito; alto para desenhar o máximo de conteúdo de uma vez.
const estreito = Size(360, 2000);

final estatisticas = {
  'total_publicacoes': 12,
  'total_usuarios': 30,
  'total_projetos': 5,
  'total_categorias': 4,
  'total_produtos': 18,
  'espaco_armazenamento_mb': 42.5,
  'publicacoes_por_status': {'rascunho': 2, 'submetido': 3, 'em_correcao': 1, 'aprovado': 5, 'arquivado': 1},
};

final usuarios = [
  for (final p in [admin, coordenadora, colaborador, alunoAutor, outroAluno]) p.json,
  {
    'id': 40,
    'nome': 'Professora Com Um Nome Bem Comprido da Silva',
    'email': 'professora.com.um.nome.bem.comprido@ifrs.edu.br',
    'perfil': 'professor',
    'status': 'pendente',
  },
];

final categorias = [cat.ensino, cat.pesquisa, {'id': 3, 'nome': 'Indissociável'}];

/// Publicação devolvida com parecer, instruções e dois arquivos (detalhe mais "cheio").
final pubCompleta = det.publicacao(
  status: 'em_correcao',
  parecer: 'Revise a introdução e inclua as referências usadas nas atividades.',
  instrucoes: 'Aplicar em duas aulas com turmas do 1º ano.',
  arquivos: [
    {'id': 1, 'nome_original': 'jogo-de-tabuleiro-versao-final-revisada.pdf', 'caminho_arquivo': 'u/1.pdf',
     'tamanho_bytes': 2048000, 'publicacao_id': 3},
    {'id': 2, 'nome_original': 'regras.docx', 'caminho_arquivo': 'u/2.docx', 'tamanho_bytes': 10240, 'publicacao_id': 3},
  ],
);

Map<String, Object> todasAsRotas() => {
      ...form.rotas(),
      '/publicacoes/': cat.catalogo,
      '/publicacoes/minhas': cat.catalogo,
      '/publicacoes/gestao': cat.catalogo,
      '/publicacoes/pendentes': cat.catalogo,
      '/publicacoes/3': pubCompleta,
      '/categorias/': categorias,
      '/projetos/': proj.projetos,
      '/usuarios/': usuarios,
      '/usuarios/professores': [coordenadora.resumo, colaborador.resumo],
      '/dashboard/estatisticas': estatisticas,
    };

Future<void> abrir(WidgetTester tester, Widget tela, {Pessoa? quem}) async {
  final auth = await entrarComo(tester, quem);
  await montarTela(tester, tela: tela, auth: auth, rotas: todasAsRotas(), tamanho: estreito);
}

void main() {
  group('Acesso (visitante)', () {
    testWidgets('login', (tester) async {
      await abrir(tester, const LoginScreen());
      expect(find.text('Entrar'), findsWidgets);
    });

    testWidgets('cadastro', (tester) async {
      await abrir(tester, const CadastroScreen());
      expect(find.text('Criar conta'), findsWidgets);
    });

    testWidgets('recuperação de senha', (tester) async {
      await abrir(tester, const RecuperarSenhaScreen());
      expect(find.byType(TextField), findsWidgets);
    });
  });

  group('Catálogo e publicação', () {
    testWidgets('catálogo do visitante', (tester) async {
      await abrir(tester, const HomeScreen());
      expect(find.text('Redações Perfeitas'), findsOneWidget);
    });

    testWidgets('catálogo de quem entrou', (tester) async {
      await abrir(tester, const HomeScreen(), quem: admin);
      expect(find.byTooltip('Painel'), findsOneWidget);
    });

    testWidgets('detalhe: as três abas, com parecer e arquivos', (tester) async {
      await abrir(tester, const PublicacaoDetailScreen(publicacaoId: 3), quem: alunoAutor);
      expect(find.text('Parecer do professor:'), findsOneWidget);
      expect(find.text('Resumo'), findsWidgets); // rótulos curtos no celular, todos visíveis
      await tester.tap(find.text('Instruções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arquivos (2)'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Abrir / baixar'), findsNWidgets(2)); // no celular, só o ícone
    });

    testWidgets('formulário em blocos', (tester) async {
      await abrir(tester, const PublicacaoFormScreen(), quem: alunoAutor);
      expect(find.text('Identificação'), findsOneWidget);
      expect(find.text('Clique para selecionar os arquivos'), findsOneWidget);
    });

    testWidgets('minhas publicações (estudante)', (tester) async {
      await abrir(tester, const PublicacoesListScreen(), quem: alunoAutor);
      expect(find.byType(PublicacoesListScreen), findsOneWidget);
    });

    testWidgets('fila de revisão (professor)', (tester) async {
      await abrir(tester, const PublicacoesListScreen(filaRevisao: true), quem: coordenadora);
      expect(find.byType(PublicacoesListScreen), findsOneWidget);
    });
  });

  group('Painel (administrador)', () {
    testWidgets('painel com a gaveta aberta', (tester) async {
      await abrir(tester, const PainelScreen(), quem: admin);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);
    });

    testWidgets('dashboard', (tester) async {
      await abrir(tester, const Scaffold(body: DashboardScreen()), quem: admin);
      expect(find.byType(DashboardScreen), findsOneWidget);
    });

    testWidgets('usuários', (tester) async {
      await abrir(tester, const Scaffold(body: UsuariosScreen()), quem: admin);
      expect(find.byType(UsuariosScreen), findsOneWidget);
    });

    testWidgets('gaveta do admin sem "Categorias" (tipos de projeto fixos, R13)', (tester) async {
      await abrir(tester, const PainelScreen(), quem: admin);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      final gaveta = find.byType(Drawer);
      expect(find.descendant(of: gaveta, matching: find.text('Projetos')), findsOneWidget);
      expect(find.descendant(of: gaveta, matching: find.text('Categorias')), findsNothing);
    });

    testWidgets('projetos (com o menu "⋮")', (tester) async {
      await abrir(tester, const Scaffold(body: ProjetosScreen(podeExcluir: true)), quem: admin);
      expect(find.byTooltip('Ações do projeto Redação no ENEM'), findsOneWidget);
    });
  });
}
