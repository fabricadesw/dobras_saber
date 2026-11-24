import 'dart:convert';
import 'package:http/http.dart' as http;

/// Converte a resposta da API em JSON, ou lança Exception com a mensagem
/// que o backend mandou em "detail" (ex.: "Categoria em uso por 2 publicações").
dynamic decodificarResposta(http.Response res, String acao) {
  final corpo = res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
  if (res.statusCode >= 200 && res.statusCode < 300) return corpo;

  var mensagem = 'Erro ao $acao (${res.statusCode}).';
  final detalhe = corpo is Map ? corpo['detail'] : null;
  if (detalhe is String) {
    mensagem = detalhe;
  } else if (detalhe is List && detalhe.isNotEmpty && detalhe.first is Map) {
    // Erros de validação do FastAPI (422)
    mensagem = (detalhe.first as Map)['msg']?.toString() ?? mensagem;
  }
  throw Exception(mensagem);
}

/// Mensagem amigável para mostrar ao usuário (heurística H9 de Nielsen):
/// - falha de conexão (API fora do ar, sem internet) vira uma frase que diz o que fazer;
/// - erro interno do servidor (5xx) não mostra o código numérico;
/// - tira o prefixo técnico "Exception: " (inclusive repetido).
String mensagemDeErro(Object e) {
  if (e is http.ClientException) return mensagemSemConexao;
  final texto = e.toString().replaceAll('Exception: ', '').trim();
  if (texto.contains('XMLHttpRequest') || texto.contains('Failed to fetch') ||
      texto.contains('SocketException') || texto.contains('Connection refused') ||
      texto.contains('ClientException')) {
    return mensagemSemConexao;
  }
  if (RegExp(r'\(5\d\d\)\.?$').hasMatch(texto)) return mensagemErroServidor;
  return texto.isEmpty ? 'Não foi possível concluir a ação.' : texto;
}

const mensagemSemConexao =
    'Não foi possível conectar ao servidor. Verifique sua conexão e tente novamente.';
const mensagemErroServidor = 'Ocorreu um erro no servidor. Tente novamente em instantes.';
