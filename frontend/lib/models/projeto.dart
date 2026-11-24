import 'area_conhecimento.dart';

/// Professor da equipe de um projeto, como vem da API pública (só id e nome).
class ProfessorResumo {
  final int id;
  final String nome;

  const ProfessorResumo({required this.id, required this.nome});

  factory ProfessorResumo.fromJson(Map<String, dynamic> json) => ProfessorResumo(
        id: (json['id'] as num).toInt(),
        nome: json['nome']?.toString() ?? '',
      );
}

class Projeto {
  final int id;
  final String nome;
  final String? descricao;
  final String status; // em_andamento | concluido | cancelado

  // Classificação: tipo (Ensino, Pesquisa, Extensão, Indissociável) + área do CNPq
  final int? categoriaId;
  final String? categoriaNome;
  final String? areaCodigo;
  final List<AreaConhecimento> areaCaminho; // da grande área até o último nível
  final bool classificacaoCompleta;

  // Equipe (RN-01): um coordenador + professores colaboradores.
  // Projetos antigos podem estar sem coordenador até o admin definir.
  final ProfessorResumo? coordenador;
  final List<ProfessorResumo> colaboradores;

  // Arquivado: congelado (sem edição e sem publicações novas). O status continua o mesmo.
  final bool arquivado;
  final DateTime? arquivadoEm;

  Projeto({
    required this.id,
    required this.nome,
    this.descricao,
    this.status = 'em_andamento',
    this.categoriaId,
    this.categoriaNome,
    this.areaCodigo,
    this.areaCaminho = const [],
    this.classificacaoCompleta = false,
    this.coordenador,
    this.colaboradores = const [],
    this.arquivado = false,
    this.arquivadoEm,
  });

  factory Projeto.fromJson(Map<String, dynamic> json) {
    final categoria = json['categoria'];
    final caminho = (json['area_caminho'] as List<dynamic>? ?? [])
        .map((a) => AreaConhecimento.fromJson(a as Map<String, dynamic>))
        .toList();
    // O último item do caminho de um projeto classificado é sempre o nível final
    if (caminho.isNotEmpty && json['classificacao_completa'] == true) {
      final ultimo = caminho.removeLast();
      caminho.add(AreaConhecimento(
        codigo: ultimo.codigo,
        nome: ultimo.nome,
        nivel: ultimo.nivel,
        codigoPai: ultimo.codigoPai,
        folha: true,
      ));
    }
    return Projeto(
      id: (json['id'] as num).toInt(),
      nome: (json['nome'] ?? json['titulo'] ?? '').toString(),
      descricao: json['descricao']?.toString(),
      status: json['status']?.toString() ?? 'em_andamento',
      categoriaId: (json['categoria_id'] as num?)?.toInt(),
      categoriaNome: categoria is Map ? categoria['nome']?.toString() : null,
      areaCodigo: json['area_codigo']?.toString(),
      areaCaminho: caminho,
      classificacaoCompleta: json['classificacao_completa'] == true,
      coordenador: json['coordenador'] is Map<String, dynamic>
          ? ProfessorResumo.fromJson(json['coordenador'] as Map<String, dynamic>)
          : null,
      colaboradores: (json['colaboradores'] as List<dynamic>? ?? [])
          .map((c) => ProfessorResumo.fromJson(c as Map<String, dynamic>))
          .toList(),
      arquivado: json['arquivado'] == true,
      arquivadoEm: DateTime.tryParse(json['arquivado_em']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'descricao': descricao,
      'status': status,
      'categoria_id': categoriaId,
      'area_codigo': areaCodigo,
    };
  }

  String get areaTexto => AreaConhecimento.caminhoTexto(areaCaminho);

  bool get semCoordenador => coordenador == null;

  bool ehCoordenador(int? usuarioId) => usuarioId != null && coordenador?.id == usuarioId;

  /// O usuário é o coordenador ou um colaborador do projeto.
  bool ehMembro(int? usuarioId) =>
      usuarioId != null && (coordenador?.id == usuarioId || colaboradores.any((c) => c.id == usuarioId));

  /// Professor pode avaliar/editar as publicações deste projeto?
  /// Mesma regra da API: equipe do projeto; projeto sem coordenador aceita qualquer professor (transição).
  bool professorPodeAtuar(int? usuarioId) => semCoordenador || ehMembro(usuarioId);

  static const statusDisponiveis = {
    'em_andamento': 'Em andamento',
    'concluido': 'Concluído',
    'cancelado': 'Cancelado',
  };

  static String rotuloStatus(String status) => statusDisponiveis[status] ?? status;
}
