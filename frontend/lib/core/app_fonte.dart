/// Escala tipográfica do Dobras do Saber (avaliação heurística P05; referência: protótipo do Figma).
///
/// Todo o app usa só estes 5 tamanhos, com a fonte Inter incluída no próprio app
/// (assets/fonts, licença SIL OFL 1.1). O menor tamanho é 12, para manter a leitura confortável (RNF-05).
class AppFonte {
  AppFonte._();

  /// Nome da família declarada no pubspec.yaml.
  static const String familia = 'Inter';

  /// Legendas, etiquetas, datas e rodapés de cards.
  static const double legenda = 12;

  /// Texto secundário (descrições curtas, rótulos de campo, links).
  static const double secundario = 13;

  /// Texto principal e botões.
  static const double corpo = 15;

  /// Títulos de seção e de diálogos.
  static const double tituloSecao = 18;

  /// Títulos de página.
  static const double tituloPagina = 22;

  /// Todos os tamanhos permitidos (usado nos testes).
  static const List<double> escala = [legenda, secundario, corpo, tituloSecao, tituloPagina];
}
