import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';
import 'core/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/publicacao_provider.dart';
import 'providers/dashboard_provider.dart';
import 'views/home_screen.dart';

void main() {
  // RNF-05 (acessibilidade): na web, o Flutter deixa a árvore de semântica desligada
  // por padrão; sem ela, leitores de tela e navegação assistiva não enxergam o app.
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..verificarSessao()),
        ChangeNotifierProvider(create: (_) => PublicacaoProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dobras do Saber',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // RF-VIS-01: o catálogo é público. O login é aberto pelo botão "Entrar".
      home: const HomeScreen(),
    );
  }
}