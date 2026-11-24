class Usuario {
  final int id;
  final String nome;
  final String email;
  final String perfil; // administrador | professor | estudante
  final String status; // ativo | inativo | pendente
  final DateTime? dataCriacao;

  Usuario({
    required this.id,
    required this.nome,
    required this.email,
    required this.perfil,
    required this.status,
    this.dataCriacao,
  });

  bool get ativo => status == 'ativo';
  bool get inativo => status == 'inativo';
  bool get pendente => status == 'pendente';

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: (json['id'] as num).toInt(),
      nome: json['nome']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      perfil: json['perfil']?.toString() ?? 'estudante',
      status: json['status']?.toString() ?? 'ativo',
      dataCriacao: DateTime.tryParse(json['data_criacao']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'email': email,
      'perfil': perfil,
      'status': status,
    };
  }

  static String rotuloPerfil(String perfil) {
    switch (perfil) {
      case 'administrador':
        return 'Administrador';
      case 'professor':
        return 'Professor';
      default:
        return 'Estudante';
    }
  }

  static String rotuloStatus(String status) {
    switch (status) {
      case 'ativo':
        return 'Ativo';
      case 'pendente':
        return 'Pendente';
      default:
        return 'Inativo';
    }
  }
}
