import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_fonte.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,

      // Fonte Inter incluída no app (assets/fonts): não depende de internet nem de servidores externos
      fontFamily: AppFonte.familia,

      // Esquema de cores global
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.greenPrimary,
        primary: AppColors.greenPrimary,
        secondary: AppColors.greenDark,
        surface: AppColors.cardBg,
        error: AppColors.redAccent,
      ),

      // Estilo da barra superior (AppBar)
      // Barras e botões principais em verde escuro em todas as telas (D3, H4):
      // contraste com o branco ≈ 6,9:1 (RNF-05). O verde #00843A fica para destaques e foco.
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.greenDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonte.familia,
          fontSize: AppFonte.tituloSecao,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),

      // Estilo dos botões
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.greenDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),

      // Campos padronizados (D3, P07; referência: protótipo do Figma): caixa branca contornada,
      // borda verde de 2 px no foco e vermelha no erro. Vale para todos os formulários e diálogos.
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        helperStyle: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
        errorStyle: const TextStyle(fontSize: AppFonte.legenda),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.campoBorda),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.campoBorda),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.greenPrimary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.redAccent, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.redAccent, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),

      // Escala tipográfica única (P05): só os 5 tamanhos de AppFonte, mínimo de 12.
      // Os estilos do Material que não usamos diretamente também seguem a escala,
      // para que botões, campos, chips e dicas não fujam dela.
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold),
        displayMedium: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold),
        displaySmall: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold),
        headlineLarge: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold),
        // Títulos dos diálogos (AlertDialog usa headlineSmall)
        headlineSmall: TextStyle(fontSize: AppFonte.tituloSecao, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(
          color: AppColors.textPrimary,
          fontSize: AppFonte.tituloPagina,
          fontWeight: FontWeight.bold,
        ),
        // Listas suspensas (DropdownButton) usam titleMedium: tamanho de texto principal
        titleMedium: TextStyle(color: AppColors.textPrimary, fontSize: AppFonte.corpo),
        titleSmall: TextStyle(fontSize: AppFonte.corpo, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: AppColors.textPrimary, fontSize: AppFonte.corpo),
        bodyMedium: TextStyle(color: AppColors.textSecondary, fontSize: AppFonte.corpo),
        bodySmall: TextStyle(fontSize: AppFonte.secundario),
        labelLarge: TextStyle(fontSize: AppFonte.corpo, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(fontSize: AppFonte.secundario),
        labelSmall: TextStyle(fontSize: AppFonte.legenda),
      ),
    );
  }
}
