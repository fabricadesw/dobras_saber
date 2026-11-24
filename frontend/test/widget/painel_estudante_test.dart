// R9e — Painel do estudante: um só caminho para criar publicação (anotação do usuário João; H4).
// Rodam sem API:  flutter test test/widget
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/views/painel/painel_screen.dart';

import 'apoio/api_falsa.dart';

Future<void> abrirPainel(WidgetTester tester, {Size tamanho = const Size(1400, 2400)}) async {
  final auth = await entrarComo(tester, alunoAutor);
  await montarTela(
    tester,
    tela: const PainelScreen(),
    auth: auth,
    tamanho: tamanho,
    rotas: {'/publicacoes/minhas': <Map<String, dynamic>>[]},
  );
}

void main() {
  testWidgets('computador: "Nova publicação" só no botão da lista, não no menu', (tester) async {
    await abrirPainel(tester);
    expect(find.text('Minhas publicações'), findsWidgets); // item do menu
    expect(find.widgetWithText(FloatingActionButton, 'Nova publicação'), findsOneWidget);
    expect(find.text('Nova publicação'), findsOneWidget); // antes aparecia também no menu
  });

  testWidgets('celular: a gaveta não repete "Nova publicação"', (tester) async {
    await abrirPainel(tester, tamanho: const Size(390, 1800));
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(Drawer), matching: find.text('Nova publicação')), findsNothing);
    expect(find.descendant(of: find.byType(Drawer), matching: find.text('Minhas publicações')), findsOneWidget);
  });
}
