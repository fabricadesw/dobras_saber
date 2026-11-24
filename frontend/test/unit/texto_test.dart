// R9a — Busca sem acentos: semAcento() normaliza o texto antes de comparar.
// Roda sem API:  flutter test test/unit
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/texto.dart';

void main() {
  test('tira acentos e passa para minúsculas', () {
    expect(semAcento('Educação Matemática'), 'educacao matematica');
    expect(semAcento('HISTÓRIA'), 'historia');
    expect(semAcento('Extensão'), 'extensao');
  });

  test('cobre as letras acentuadas do português', () {
    expect(semAcento('áàâã éê í óôõ ú ç'), 'aaaa ee i ooo u c');
    expect(semAcento('ÁÀÂÃ ÉÊ Í ÓÔÕ Ú Ç'), 'aaaa ee i ooo u c');
    expect(semAcento('Linguística, Letras e Artes'), 'linguistica, letras e artes');
  });

  test('não mexe em números, pontuação e texto sem acento', () {
    expect(semAcento('Redação nota 1000!'), 'redacao nota 1000!');
    expect(semAcento('arduino'), 'arduino');
    expect(semAcento(''), '');
  });
}
