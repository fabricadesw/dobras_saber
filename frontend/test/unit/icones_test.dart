// D2 — Ícones padronizados (avaliação heurística P06, H4).
// Todo o app usa ícones de contorno (estilo do protótipo) e um ícone por conceito.
// Roda sem API:  flutter test test/unit
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Todos os usos de `Icons.nome` em lib/, com arquivo e linha.
List<(String, String)> usosDeIcones() {
  final padrao = RegExp(r'Icons\.([a-z0-9_]+)');
  final usos = <(String, String)>[];
  for (final arquivo in Directory('lib').listSync(recursive: true).whereType<File>()) {
    if (!arquivo.path.endsWith('.dart')) continue;
    final linhas = arquivo.readAsLinesSync();
    for (var i = 0; i < linhas.length; i++) {
      for (final m in padrao.allMatches(linhas[i])) {
        usos.add((m.group(1)!, '${arquivo.path}:${i + 1}'));
      }
    }
  }
  return usos;
}

void main() {
  test('nenhum ícone nos estilos arredondado ou reto (rounded/sharp)', () {
    final fora = usosDeIcones().where((u) => u.$1.endsWith('_rounded') || u.$1.endsWith('_sharp'));
    expect(fora.map((u) => '${u.$1} em ${u.$2}'), isEmpty);
  });

  test('ícones cheios que têm versão de contorno não são usados', () {
    // Versões cheias substituídas na D2 pelas de contorno
    const cheios = {'person', 'send', 'check_circle', 'upload_file', 'menu_book', 'folder_open', 'storage', 'person_add_alt_1'};
    final fora = usosDeIcones().where((u) => cheios.contains(u.$1));
    expect(fora.map((u) => '${u.$1} em ${u.$2}'), isEmpty);
  });

  test('um ícone por conceito: "fechar" usa sempre close', () {
    final fora = usosDeIcones().where((u) => u.$1 == 'clear');
    expect(fora.map((u) => u.$2), isEmpty);
  });

  test('um ícone por conceito: dashboard_outlined só no item Dashboard do painel (R11)', () {
    // O botão "Painel" do catálogo usa work_outline (área de trabalho), válido para todos os perfis
    final usos = usosDeIcones().where((u) => u.$1 == 'dashboard_outlined').map((u) => u.$2).toList();
    expect(usos.length, 1, reason: 'usos: $usos');
    expect(usos.single, contains('painel_screen.dart'));
    expect(usosDeIcones().where((u) => u.$1 == 'work_outline').map((u) => u.$2),
        everyElement(contains('home_screen.dart')));
  });
}
