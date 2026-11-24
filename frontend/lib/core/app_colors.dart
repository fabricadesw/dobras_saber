import 'package:flutter/material.dart';

class AppColors {
  // --- Cores Principais (Identidade IFRS) ---
  // Verde IFRS ajustado para contraste WCAG 2.2 (texto branco sobre ele: 4,81:1; o #009640 dava 3,86:1)
  static const Color greenPrimary = Color(0xFF00843A);
  static const Color greenDark = Color(0xFF00662B);    // Verde Escuro
  static const Color greenLight = Color(0xFFE6F4EA);   // Verde Leve
  static const Color redAccent = Color(0xFFE31C23);    // Vermelho Acento

  // --- Aliases de compatibilidade ---
  static const Color primary = greenPrimary;
  static const Color primaryLight = greenLight;
  static const Color accent = redAccent;

  // --- Fundo e Superfícies ---
  // Fundo geral levemente esverdeado (tom do protótipo): destaca os cards brancos sem borda pesada
  static const Color background = Color(0xFFEEF3F0);
  static const Color cardBg = Color(0xFFFFFFFF);       // Fundo de Cards
  static const Color surface = Color(0xFFFFFFFF);      // Superfície branca
  static const Color border = Color(0xFFE2E8F0);       // Linhas e bordas
  // Borda dos campos de formulário: contraste 3,27:1 com o branco (WCAG 1.4.11, contraste de
  // componentes ≥ 3:1). A borda clara acima (1,23:1) fica só para divisórias e cards.
  static const Color campoBorda = Color(0xFF858F9F);
  // Borda suave dos cards do catálogo, no mesmo tom esverdeado do fundo
  static const Color cardBorda = Color(0xFFDCE5DF);

  /// Cor de identificação do tipo de projeto (faixa à esquerda do card do catálogo).
  /// É só um reforço visual: o nome do tipo continua escrito no selo (não depende só de cor).
  static Color corTipoProjeto(String? nome) {
    final n = (nome ?? '').toLowerCase();
    if (n.startsWith('ens')) return const Color(0xFF15803D);   // Ensino: verde
    if (n.startsWith('pesq')) return const Color(0xFF1D4ED8);  // Pesquisa: azul
    if (n.startsWith('exten')) return const Color(0xFFC2410C); // Extensão: laranja
    if (n.startsWith('indis')) return const Color(0xFF0E7490); // Indissociável: azul-petróleo
    return greenDark;
  }

  // --- Tipografia ---
  static const Color textPrimary = Color(0xFF0F172A);
  // Um pouco mais escuro para manter ≥ 4,5:1 também sobre o fundo esverdeado (5,2:1; no branco 5,9:1)
  static const Color textSecondary = Color(0xFF586678);

  // --- Cores Semânticas de Status ---
  static const Color rascunho = Color(0xFF64748B);    // Cinza
  static const Color submetido = Color(0xFFD97706);   // Âmbar
  static const Color emCorrecao = Color(0xFFDC2626);  // Vermelho
  static const Color aprovado = Color(0xFF16A34A);    // Verde
  static const Color arquivado = Color(0xFF475569);   // Ardósia (fora do catálogo)

  // --- Etiqueta do tipo de produto (RN-14) — contraste 7,39:1 (RNF-05) ---
  static const Color tipoProdutoFundo = Color(0xFFF3E8FF);
  static const Color tipoProdutoTexto = Color(0xFF6B21A8);

  // --- Texto dos selos de status (RNF-05) ---
  // Tons escuros das cores de status para o TEXTO dos selos, com contraste >= 4,5:1
  // sobre o fundo claro do selo (a cor de status pura continua no fundo e na bolinha).
  static const Color rascunhoTexto = Color(0xFF475569);
  static const Color submetidoTexto = Color(0xFF92400E);
  static const Color emCorrecaoTexto = Color(0xFFB91C1C);
  static const Color aprovadoTexto = Color(0xFF166534);
  static const Color arquivadoTexto = Color(0xFF334155);

  static Color getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'submetido':
        return submetidoTexto;
      case 'em_correcao':
        return emCorrecaoTexto;
      case 'aprovado':
        return aprovadoTexto;
      case 'arquivado':
        return arquivadoTexto;
      case 'rascunho':
      default:
        return rascunhoTexto;
    }
  }

  // --- Funções Auxiliares de Status ---
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'submetido':
        return submetido;
      case 'em_correcao':
        return emCorrecao;
      case 'aprovado':
        return aprovado;
      case 'arquivado':
        return arquivado;
      case 'rascunho':
      default:
        return rascunho;
    }
  }

  static String getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'submetido':
        return 'Submetido';
      case 'em_correcao':
        return 'Em correção';
      case 'aprovado':
        return 'Aprovado';
      case 'arquivado':
        return 'Arquivado';
      case 'rascunho':
      default:
        return 'Rascunho';
    }
  }
}