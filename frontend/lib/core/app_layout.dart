import 'package:flutter/widgets.dart';

/// Tamanhos de tela do Dobras do Saber (RNF-02; avaliação heurística P17).
///
/// Todas as telas usam as mesmas três faixas de largura, em vez de números
/// diferentes espalhados pelo código:
/// - **celular**: menos de 600 px;
/// - **tablet**: de 600 a 1023 px;
/// - **computador**: 1024 px ou mais.
enum TipoTela { celular, tablet, computador }

class AppLayout {
  AppLayout._();

  /// A partir desta largura é tablet.
  static const double larguraTablet = 600;

  /// A partir desta largura é computador.
  static const double larguraComputador = 1024;

  static TipoTela tipoPorLargura(double largura) {
    if (largura >= larguraComputador) return TipoTela.computador;
    if (largura >= larguraTablet) return TipoTela.tablet;
    return TipoTela.celular;
  }

  static TipoTela tipo(BuildContext context) => tipoPorLargura(MediaQuery.sizeOf(context).width);

  static bool ehCelular(BuildContext context) => tipo(context) == TipoTela.celular;
  static bool ehComputador(BuildContext context) => tipo(context) == TipoTela.computador;

  /// Margem lateral da página: menor no celular para sobrar espaço ao conteúdo.
  static double margem(BuildContext context) => ehCelular(context) ? 16 : 24;

  /// Colunas da grade de cards conforme a largura disponível para ela
  /// (não a da tela: no computador a barra de filtros ocupa parte do espaço).
  /// Largura disponível a partir da qual uma linha de lista (ex.: usuário) cabe numa linha só;
  /// abaixo dela, as informações são empilhadas.
  static const double larguraLinhaCompleta = 760;

  /// Colunas dos cartões de números do Dashboard conforme a largura disponível.
  static int colunasCartoes(double larguraDisponivel) {
    if (larguraDisponivel >= 1100) return 5;
    if (larguraDisponivel >= larguraLinhaCompleta) return 3;
    if (larguraDisponivel >= 420) return 2;
    return 1;
  }

  static int colunasGrade(double larguraDisponivel) {
    if (larguraDisponivel < 560) return 1;
    if (larguraDisponivel < 1000) return 2;
    return 3;
  }
}
