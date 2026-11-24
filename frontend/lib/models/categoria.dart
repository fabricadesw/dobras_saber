class Categoria {
  final int id;
  final String nome;
  final String? descricao;

  Categoria({
    required this.id,
    required this.nome,
    this.descricao,
  });

  factory Categoria.fromJson(Map<String, dynamic> json) {
    return Categoria(
      id: (json['id'] as num).toInt(),
      nome: json['nome']?.toString() ?? '',
      descricao: json['descricao']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'descricao': descricao,
    };
  }
}
