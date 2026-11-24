// D3 — Campos e cores padronizados no tema (avaliação heurística P07, H4; RNF-05).
// Roda sem API:  flutter test test/unit
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/app_colors.dart';
import 'package:frontend/core/app_theme.dart';

/// Razão de contraste da WCAG 2.2 entre duas cores (1:1 a 21:1).
double contraste(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (claro, escuro) = la > lb ? (la, lb) : (lb, la);
  return (claro + 0.05) / (escuro + 0.05);
}

Color corDaBorda(InputBorder? borda) => (borda as OutlineInputBorder).borderSide.color;

void main() {
  final tema = AppTheme.lightTheme;
  final campos = tema.inputDecorationTheme;

  test('campos: caixa branca contornada com cantos de 8', () {
    expect(campos.filled, isTrue);
    expect(campos.fillColor, AppColors.surface);
    for (final borda in [campos.border, campos.enabledBorder, campos.focusedBorder, campos.errorBorder]) {
      expect(borda, isA<OutlineInputBorder>());
      expect((borda as OutlineInputBorder).borderRadius, BorderRadius.circular(8));
    }
  });

  test('foco em verde (2 px) e erro em vermelho', () {
    final foco = (campos.focusedBorder as OutlineInputBorder).borderSide;
    expect(foco.color, AppColors.greenPrimary);
    expect(foco.width, 2);
    expect(corDaBorda(campos.errorBorder), AppColors.redAccent);
  });

  test('borda do campo visível: contraste ≥ 3:1 com o fundo (WCAG 1.4.11)', () {
    expect(contraste(corDaBorda(campos.enabledBorder), AppColors.surface), greaterThanOrEqualTo(3.0));
    expect(contraste(corDaBorda(campos.focusedBorder), AppColors.surface), greaterThanOrEqualTo(3.0));
  });

  test('barras e botões principais no mesmo verde, com texto branco legível (≥ 4,5:1)', () {
    expect(tema.appBarTheme.backgroundColor, AppColors.greenDark);
    final botao = tema.elevatedButtonTheme.style!.backgroundColor!.resolve({});
    expect(botao, AppColors.greenDark);
    expect(contraste(AppColors.greenDark, Colors.white), greaterThanOrEqualTo(4.5));
  });

  test('telas de acesso não repetem estilo de borda próprio (usam o tema)', () {
    for (final caminho in [
      'lib/views/login_screen.dart',
      'lib/views/cadastro_screen.dart',
      'lib/views/recuperar_senha_screen.dart',
    ]) {
      expect(File(caminho).readAsStringSync(), isNot(contains('OutlineInputBorder')), reason: caminho);
    }
  });

  test('fundo esverdeado mantém o texto secundário legível (≥ 4,5:1)', () {
    expect(contraste(AppColors.textSecondary, AppColors.background), greaterThanOrEqualTo(4.5));
    expect(contraste(AppColors.textSecondary, AppColors.cardBg), greaterThanOrEqualTo(4.5));
  });

  test('faixa dos cards: uma cor para cada tipo de projeto (aceita "Extenção")', () {
    final cores = {
      for (final t in ['Ensino', 'Pesquisa', 'Extensão', 'Indissociável']) AppColors.corTipoProjeto(t),
    };
    expect(cores.length, 4);
    expect(AppColors.corTipoProjeto('Extenção'), AppColors.corTipoProjeto('Extensão'));
    expect(AppColors.corTipoProjeto('Outro'), AppColors.greenDark);
  });
}
