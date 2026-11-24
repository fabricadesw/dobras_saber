/// Item da tabela de Áreas do Conhecimento do CNPq.
/// Níveis: 1 grande área, 2 área, 3 subárea, 4 especialidade.
class AreaConhecimento {
  final String codigo; // 8 dígitos, ex.: 10303022
  final String nome;
  final int nivel;
  final String? codigoPai;

  /// true = não tem subdivisões; é onde a classificação termina.
  final bool folha;

  AreaConhecimento({
    required this.codigo,
    required this.nome,
    required this.nivel,
    this.codigoPai,
    this.folha = false,
  });

  factory AreaConhecimento.fromJson(Map<String, dynamic> json) {
    return AreaConhecimento(
      codigo: json['codigo']?.toString() ?? '',
      nome: json['nome']?.toString() ?? '',
      nivel: (json['nivel'] as num?)?.toInt() ?? 1,
      codigoPai: json['codigo_pai']?.toString(),
      folha: json['folha'] == true,
    );
  }

  static const nomesNiveis = ['Grande área', 'Área', 'Subárea', 'Especialidade'];

  String get nomeNivel => nomesNiveis[(nivel - 1).clamp(0, 3)];

  /// "Ciências Exatas e da Terra › Ciência da Computação › ..."
  static String caminhoTexto(List<AreaConhecimento> caminho) => caminho.map((a) => a.nome).join(' › ');
}
