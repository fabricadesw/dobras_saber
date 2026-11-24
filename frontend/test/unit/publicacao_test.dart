// T1 — Testes de unidade: modelos Publicacao e Produto (arquivos anexados).
// Rodam sem API e sem navegador:  flutter test test/unit
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/produto.dart';
import 'package:frontend/models/publicacao.dart';

/// JSON no formato devolvido por GET /publicacoes/{id}.
Map<String, dynamic> publicacaoJson({
  String status = 'aprovado',
  String? motivo,
  String? arquivadoEm,
  String? parecer,
  String? instrucoes,
}) =>
    {
      'id': 3,
      'titulo': 'Redações Perfeitas',
      'resumo': 'Um compilado de 10 redações nota 1000.',
      'conteudo': 'Pdf_link',
      'instrucoes_uso': instrucoes,
      'tipo_produto': 'manual',
      'tipo_produto_nome': 'Manual',
      'status': status,
      'parecer_professor': parecer,
      'motivo_arquivamento': motivo,
      'arquivado_em': arquivadoEm,
      'data_criacao': '2026-11-09T10:00:00',
      'autor': {'id': 5, 'nome': 'Aluno B', 'email': 'alunoB@ifrs.edu.br', 'perfil': 'estudante', 'status': 'ativo'},
      'categoria': {'id': 1, 'nome': 'Ensino'},
      'projeto': {
        'id': 7,
        'nome': 'Redação no ENEM',
        'coordenador': {'id': 10, 'nome': 'Profa. Ana'},
        'colaboradores': [],
        'arquivado': false,
      },
      'produtos': [
        {
          'id': 1,
          'nome_original': 'logo.png',
          'caminho_arquivo': '/static/uploads/abc.png',
          'tipo_mime': 'image/png',
          'tamanho_bytes': 117736,
          'publicacao_id': 3,
        },
      ],
    };

void main() {
  group('Publicacao.fromJson', () {
    test('lê dados, autor, tipo, projeto e arquivos', () {
      final p = Publicacao.fromJson(publicacaoJson());
      expect(p.id, 3);
      expect(p.titulo, 'Redações Perfeitas');
      expect(p.status, 'aprovado');
      expect(p.dataCriacao, DateTime(2026, 11, 9, 10));
      expect(p.autor?.email, 'alunoB@ifrs.edu.br');
      expect(p.categoria?.nome, 'Ensino');
      expect(p.projeto?.nome, 'Redação no ENEM');
      expect(p.projeto?.coordenador?.nome, 'Profa. Ana');
      expect(p.produtos.single.nomeOriginal, 'logo.png');
    });

    test('lê o tipo de produto; publicação antiga fica sem tipo (pendente)', () {
      final p = Publicacao.fromJson(publicacaoJson());
      expect(p.tipoProduto, 'manual');
      expect(p.tipoProdutoNome, 'Manual');
      final antiga = Publicacao.fromJson({'id': 1, 'titulo': 'Antiga'});
      expect(antiga.tipoProduto, isNull);
      expect(antiga.tipoProdutoNome, isNull);
    });

    test('lê as instruções de uso (opcionais)', () {
      expect(Publicacao.fromJson(publicacaoJson(instrucoes: 'Aplicar em 2 aulas.')).instrucoesUso,
          'Aplicar em 2 aulas.');
      expect(Publicacao.fromJson(publicacaoJson()).instrucoesUso, isNull);
    });

    test('lê o motivo e a data do arquivamento', () {
      final p = Publicacao.fromJson(
          publicacaoJson(status: 'arquivado', motivo: 'Conteúdo desatualizado', arquivadoEm: '2026-11-09T13:00:00'));
      expect(p.arquivada, isTrue);
      expect(p.motivoArquivamento, 'Conteúdo desatualizado');
      expect(p.arquivadoEm, DateTime(2026, 11, 9, 13));
    });

    test('catálogo público: parecer e motivo chegam vazios', () {
      final p = Publicacao.fromJson(publicacaoJson());
      expect(p.parecerProfessor, isNull);
      expect(p.motivoArquivamento, isNull);
    });

    test('campos ausentes usam valores seguros', () {
      final p = Publicacao.fromJson({'id': 1});
      expect(p.titulo, '');
      expect(p.status, 'rascunho');
      expect(p.projeto, isNull);
      expect(p.produtos, isEmpty);
    });
  });

  group('Regras da publicação', () {
    test('editavelPeloAutor: só rascunho e em correção', () {
      bool editavel(String s) => Publicacao.fromJson(publicacaoJson(status: s)).editavelPeloAutor;
      expect(editavel('rascunho'), isTrue);
      expect(editavel('em_correcao'), isTrue);
      expect(editavel('submetido'), isFalse);
      expect(editavel('aprovado'), isFalse);
      expect(editavel('arquivado'), isFalse);
    });

    test('arquivada: só no estado "arquivado"', () {
      expect(Publicacao.fromJson(publicacaoJson(status: 'arquivado')).arquivada, isTrue);
      expect(Publicacao.fromJson(publicacaoJson(status: 'aprovado')).arquivada, isFalse);
    });
  });

  group('Produto (arquivo anexado)', () {
    final logo = Publicacao.fromJson(publicacaoJson()).produtos.single;

    test('extensão em minúsculas', () {
      expect(logo.extensao, 'png');
      expect(Produto.fromJson({'id': 1, 'nome_original': 'Relatorio.PDF'}).extensao, 'pdf');
      expect(Produto.fromJson({'id': 1, 'nome_original': 'sem_extensao'}).extensao, '');
    });

    test('tamanho formatado (B, KB e MB com vírgula)', () {
      expect(logo.tamanhoFormatado, '115 KB'); // o mesmo que aparece na tela
      expect(Produto.formatarTamanho(500), '500 B');
      expect(Produto.formatarTamanho(2048), '2 KB');
      expect(Produto.formatarTamanho(1572864), '1,5 MB');
      expect(Produto.formatarTamanho(5 * 1024 * 1024), '5,0 MB');
    });

    test('URL completa termina no caminho servido pela API', () {
      expect(logo.url, endsWith('/static/uploads/abc.png'));
    });

    test('regras de upload iguais às do backend (RNF-06)', () {
      expect(Produto.extensoesPermitidas, ['pdf', 'png', 'jpg', 'jpeg', 'docx', 'pptx', 'xlsx', 'zip']);
      expect(Produto.tamanhoMaximoMb, 20);
    });
  });
}
