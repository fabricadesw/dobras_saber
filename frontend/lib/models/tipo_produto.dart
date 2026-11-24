/// Tipo de produto (RN-14): lista fixa do FORPROEX (2007, Quadro 9) + "Material didático".
/// Vem de GET /tipos-produto/, já na ordem de exibição ("Outros" por último).
class TipoProduto {
  final String codigo;
  final String nome;
  final String definicao;

  const TipoProduto({required this.codigo, required this.nome, required this.definicao});

  factory TipoProduto.fromJson(Map<String, dynamic> json) => TipoProduto(
        codigo: json['codigo']?.toString() ?? '',
        nome: json['nome']?.toString() ?? '',
        definicao: json['definicao']?.toString() ?? '',
      );
}
