import '../core/app_config.dart';

/// Arquivo anexado a uma publicação (tabela "produtos" no backend).
class Produto {
  final int id;
  final String nomeOriginal;
  final String caminhoArquivo; // ex.: /static/uploads/uuid.pdf
  final String? tipoMime;
  final int? tamanhoBytes;
  final int publicacaoId;

  /// RN-08: quando quem enviou aceitou a declaração de autorização de divulgação
  /// (null nos arquivos enviados antes da regra).
  final DateTime? autorizacaoDivulgacaoEm;

  Produto({
    required this.id,
    required this.nomeOriginal,
    required this.caminhoArquivo,
    this.tipoMime,
    this.tamanhoBytes,
    required this.publicacaoId,
    this.autorizacaoDivulgacaoEm,
  });

  factory Produto.fromJson(Map<String, dynamic> json) {
    return Produto(
      id: (json['id'] as num).toInt(),
      nomeOriginal: json['nome_original']?.toString() ?? 'arquivo',
      caminhoArquivo: json['caminho_arquivo']?.toString() ?? '',
      tipoMime: json['tipo_mime']?.toString(),
      tamanhoBytes: (json['tamanho_bytes'] as num?)?.toInt(),
      publicacaoId: (json['publicacao_id'] as num?)?.toInt() ?? 0,
      autorizacaoDivulgacaoEm: _lerDataUtc(json['autorizacao_divulgacao_em']),
    );
  }

  /// O backend grava em UTC sem fuso ("2026-11-19T19:30:00"); converte para o horário local.
  static DateTime? _lerDataUtc(Object? valor) {
    if (valor == null) return null;
    var texto = valor.toString();
    final temFuso = texto.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(texto);
    if (!temFuso) texto = '${texto}Z';
    return DateTime.tryParse(texto)?.toLocal();
  }

  /// dd/mm/aaaa
  static String formatarData(DateTime data) {
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year}';
  }

  /// Endereço completo para abrir/baixar o arquivo.
  String get url => '${AppConfig.baseUrl}$caminhoArquivo';

  String get extensao {
    final i = nomeOriginal.lastIndexOf('.');
    return i < 0 ? '' : nomeOriginal.substring(i + 1).toLowerCase();
  }

  String get tamanhoFormatado => formatarTamanho(tamanhoBytes ?? 0);

  static String formatarTamanho(int bytes) {
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  /// Regras de upload — as mesmas do backend (RNF-06).
  static const extensoesPermitidas = ['pdf', 'png', 'jpg', 'jpeg', 'docx', 'pptx', 'xlsx', 'zip'];
  static const tamanhoMaximoMb = 20;
}
