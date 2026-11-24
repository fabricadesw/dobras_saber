// D1 — Escala tipográfica (avaliação heurística P05; RNF-05).
// Garante que o app usa só os 5 tamanhos de AppFonte (mínimo 12) e a fonte Inter.
// Roda sem API:  flutter test test/unit
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/app_fonte.dart';
import 'package:frontend/core/app_theme.dart';

void main() {
  test('escala tem 5 tamanhos, do menor (12) ao maior (22)', () {
    expect(AppFonte.escala, [12, 13, 15, 18, 22]);
  });

  test('nenhum arquivo de lib/ usa tamanho de fonte escrito à mão', () {
    final numeroFixo = RegExp(r'fontSize:\s*\d');
    final culpados = <String>[];
    for (final arquivo in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!arquivo.path.endsWith('.dart') || arquivo.path.endsWith('app_fonte.dart')) continue;
      final linhas = arquivo.readAsLinesSync();
      for (var i = 0; i < linhas.length; i++) {
        if (numeroFixo.hasMatch(linhas[i])) culpados.add('${arquivo.path}:${i + 1}');
      }
    }
    expect(culpados, isEmpty, reason: 'Use as constantes de AppFonte.');
  });

  test('o tema usa a fonte Inter e só tamanhos da escala', () {
    final tema = AppTheme.lightTheme;
    final t = tema.textTheme;
    final estilos = {
      'displayLarge': t.displayLarge, 'displayMedium': t.displayMedium, 'displaySmall': t.displaySmall,
      'headlineLarge': t.headlineLarge, 'headlineMedium': t.headlineMedium, 'headlineSmall': t.headlineSmall,
      'titleLarge': t.titleLarge, 'titleMedium': t.titleMedium, 'titleSmall': t.titleSmall,
      'bodyLarge': t.bodyLarge, 'bodyMedium': t.bodyMedium, 'bodySmall': t.bodySmall,
      'labelLarge': t.labelLarge, 'labelMedium': t.labelMedium, 'labelSmall': t.labelSmall,
    };
    estilos.forEach((nome, estilo) {
      expect(estilo?.fontFamily, AppFonte.familia, reason: nome);
      expect(AppFonte.escala, contains(estilo?.fontSize), reason: '$nome = ${estilo?.fontSize}');
    });
    expect(tema.appBarTheme.titleTextStyle?.fontSize, AppFonte.tituloSecao);
  });

  test('a fonte está declarada no pubspec e os arquivos existem', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: Inter'));
    for (final peso in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      expect(File('assets/fonts/Inter-$peso.ttf').existsSync(), isTrue, reason: peso);
    }
    expect(File('assets/fonts/LICENSE-Inter.txt').existsSync(), isTrue);
  });

  testWidgets('o tema do app chega às telas com a fonte Inter', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(body: Text('x')),
    ));
    final tema = Theme.of(tester.element(find.text('x')));
    expect(tema.textTheme.bodyMedium?.fontFamily, AppFonte.familia);
    expect(tema.textTheme.bodyMedium?.fontSize, AppFonte.corpo);
  });
}
