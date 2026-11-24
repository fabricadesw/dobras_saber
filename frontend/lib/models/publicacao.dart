import 'usuario.dart';
import 'categoria.dart';
import 'projeto.dart';
import 'produto.dart';

class Publicacao {
  final int id;
  final String titulo;
  final String? resumo;
  final String conteudo;
  final String? instrucoesUso; // opcional (D5): como aplicar o material
  // Tipo de produto (RN-14). Null = "tipo de produto pendente" (publicação antiga)
  final String? tipoProduto;
  final String? tipoProdutoNome;
  final String status;
  final String? parecerProfessor;
  // Arquivamento (RN-06): motivo visível só ao autor, professores e admin
  final String? motivoArquivamento;
  final DateTime? arquivadoEm;
  final DateTime dataCriacao;
  final Usuario? autor;
  final Categoria? categoria;
  final Projeto? projeto;
  final List<Produto> produtos; // arquivos anexados

  Publicacao({
    required this.id,
    required this.titulo,
    this.resumo,
    required this.conteudo,
    this.instrucoesUso,
    this.tipoProduto,
    this.tipoProdutoNome,
    required this.status,
    this.parecerProfessor,
    this.motivoArquivamento,
    this.arquivadoEm,
    required this.dataCriacao,
    this.autor,
    this.categoria,
    this.projeto,
    this.produtos = const [],
  });

  /// O autor ainda pode alterar: rascunho ou devolvida para correção.
  bool get editavelPeloAutor => status == 'rascunho' || status == 'em_correcao';

  /// Aprovada retirada do catálogo: congelada até ser desarquivada.
  bool get arquivada => status == 'arquivado';

  factory Publicacao.fromJson(Map<String, dynamic> json) {
    return Publicacao(
      id: (json['id'] as num).toInt(),
      titulo: json['titulo']?.toString() ?? '',
      resumo: json['resumo']?.toString(),
      conteudo: json['conteudo']?.toString() ?? '',
      instrucoesUso: json['instrucoes_uso']?.toString(),
      tipoProduto: json['tipo_produto']?.toString(),
      tipoProdutoNome: json['tipo_produto_nome']?.toString(),
      status: json['status']?.toString() ?? 'rascunho',
      parecerProfessor: json['parecer_professor']?.toString(),
      motivoArquivamento: json['motivo_arquivamento']?.toString(),
      arquivadoEm: DateTime.tryParse(json['arquivado_em']?.toString() ?? ''),
      dataCriacao: DateTime.tryParse(json['data_criacao']?.toString() ?? '') ?? DateTime.now(),
      autor: json['autor'] != null ? Usuario.fromJson(json['autor']) : null,
      categoria: json['categoria'] != null ? Categoria.fromJson(json['categoria']) : null,
      projeto: json['projeto'] != null ? Projeto.fromJson(json['projeto']) : null,
      produtos: (json['produtos'] as List<dynamic>? ?? [])
          .map((p) => Produto.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}