/// Utilidades de texto usadas nas buscas do app.
library;

const _comAcento = 'áàâãäåéèêëíìîïóòôõöúùûüçñýÿ';
const _semAcento = 'aaaaaaeeeeiiiiooooouuuucnyy';

/// Normaliza um texto para comparar em buscas: minúsculas e sem acentos.
/// Ex.: "Educação Matemática" → "educacao matematica"; "HISTÓRIA" → "historia".
/// Feito à mão (sem pacote novo); cobre as letras acentuadas do português e do espanhol.
String semAcento(String texto) {
  final minusculo = texto.toLowerCase();
  final saida = StringBuffer();
  for (final rune in minusculo.runes) {
    final letra = String.fromCharCode(rune);
    final i = _comAcento.indexOf(letra);
    saida.write(i >= 0 ? _semAcento[i] : letra);
  }
  return saida.toString();
}
