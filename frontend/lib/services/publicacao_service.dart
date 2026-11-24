import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/api_resposta.dart';
import '../core/app_config.dart';
import '../core/custom_http_client.dart';
import '../models/produto.dart';
import '../models/publicacao.dart';

/// Qual listagem da API usar:
/// - publico: GET /publicacoes/        (somente aprovadas, sem login)
/// - minhas:  GET /publicacoes/minhas  (publicações do usuário logado)
/// - gestao:  GET /publicacoes/gestao  (todas; administrador e professor)
/// - fila:    GET /publicacoes/pendentes (fila de revisão: submetidas; o professor
///            vê só as dos projetos da sua equipe, o admin vê todas)
enum EscopoPublicacoes { publico, minhas, gestao, fila }

class PublicacaoService {
  final CustomHttpClient _http = CustomHttpClient();

  Future<List<Publicacao>> listarPublicacoes({
    String? busca,
    String? status,
    EscopoPublicacoes escopo = EscopoPublicacoes.publico,
    int skip = 0,
    int limit = 20,
  }) async {
    final queryParams = <String, String>{
      'skip': skip.toString(),
      'limite': limit.toString(), // o backend espera "limite"
    };

    if (busca != null && busca.trim().isNotEmpty) {
      queryParams['busca'] = busca;
    }
    // A rota pública só devolve aprovadas, então o filtro de status só vale nas outras
    // (a fila de revisão já traz só as submetidas)
    if (escopo != EscopoPublicacoes.publico &&
        escopo != EscopoPublicacoes.fila &&
        status != null &&
        status.trim().isNotEmpty) {
      queryParams['status'] = status;
    }

    final caminho = switch (escopo) {
      EscopoPublicacoes.publico => '/publicacoes/',
      EscopoPublicacoes.minhas => '/publicacoes/minhas',
      EscopoPublicacoes.gestao => '/publicacoes/gestao',
      EscopoPublicacoes.fila => '/publicacoes/pendentes',
    };
    final uri = Uri.parse('${AppConfig.baseUrl}$caminho').replace(queryParameters: queryParams);

    // Erros de rede (backend fora do ar, CORS, IP errado) agora sobem para o
    // provider em vez de virar uma lista vazia silenciosa.
    final response = await _http.get(uri);

    if (response.statusCode != 200) {
      debugPrint('GET $uri -> ${response.statusCode}: ${response.body}');
      throw Exception('Servidor respondeu ${response.statusCode} ao listar publicações.');
    }

    final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
    List<dynamic> listJson = [];

    if (decoded is List) {
      listJson = decoded;
    } else if (decoded is Map<String, dynamic>) {
      listJson = decoded['publicacoes'] ?? decoded['items'] ?? decoded['data'] ?? [];
    }

    final List<Publicacao> publicacoes = [];
    for (final json in listJson) {
      try {
        publicacoes.add(Publicacao.fromJson(json as Map<String, dynamic>));
      } catch (e) {
        debugPrint('Erro ao converter a publicação ID ${json is Map ? json['id'] : '?'}: $e');
      }
    }

    if (listJson.isNotEmpty && publicacoes.isEmpty) {
      throw Exception('Nenhuma publicação pôde ser convertida (formato do JSON incompatível). Veja o console.');
    }

    return publicacoes;
  }

  Future<Publicacao> obterPublicacao(int id) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$id');
    final response = await _http.get(uri);

    if (response.statusCode == 200) {
      return Publicacao.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw Exception("Publicação não encontrada.");
    }
  }

  Future<Publicacao> criarPublicacao({
    required String titulo,
    String? resumo,
    required String conteudo,
    String? instrucoesUso,
    String? tipoProduto, // obrigatório na API (RN-14)
    int? categoriaId,
    int? projetoId,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/');
    final payload = {
      'titulo': titulo,
      'resumo': resumo,
      'conteudo': conteudo,
      'instrucoes_uso': instrucoesUso,
      if (tipoProduto != null) 'tipo_produto': tipoProduto,
      if (categoriaId != null) 'categoria_id': categoriaId,
      if (projetoId != null) 'projeto_id': projetoId,
    };

    final response = await _http.post(uri, body: payload);

    if (response.statusCode == 201) {
      return Publicacao.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? "Erro ao criar publicação.");
    }
  }

  /// PUT /publicacoes/{id} — autor (rascunho ou em correção), professor ou admin.
  /// O tipo e a área vêm do projeto, por isso não são enviados.
  Future<Publicacao> atualizarPublicacao({
    required int id,
    required String titulo,
    String? resumo,
    required String conteudo,
    String? instrucoesUso, // vazio ou null apaga as instruções
    String? tipoProduto,
    required int projetoId,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$id');
    final response = await _http.put(uri, body: {
      'titulo': titulo,
      'resumo': resumo,
      'conteudo': conteudo,
      'instrucoes_uso': instrucoesUso,
      if (tipoProduto != null) 'tipo_produto': tipoProduto,
      'projeto_id': projetoId,
    });
    return Publicacao.fromJson(decodificarResposta(response, 'salvar a publicação'));
  }

  /// POST /publicacoes/{id}/produtos/ — anexa um arquivo (PDF, imagens, Office, ZIP; até 20 MB).
  /// RN-08: só é chamado depois que o usuário marca a declaração de autorização no formulário;
  /// o aceite vai junto e a data fica gravada no backend.
  Future<Produto> anexarArquivo(int publicacaoId, List<int> bytes, String nomeArquivo) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$publicacaoId/produtos/');
    final response = await _http.enviarArquivo(
      uri,
      campo: 'arquivo',
      bytes: bytes,
      nomeArquivo: nomeArquivo,
      campos: const {'declaracao_autorizacao': 'true'},
    );
    return Produto.fromJson(decodificarResposta(response, 'anexar "$nomeArquivo"'));
  }

  /// DELETE /produtos/{id} — remove um arquivo anexado.
  Future<void> removerArquivo(int produtoId) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/produtos/$produtoId');
    decodificarResposta(await _http.delete(uri), 'remover arquivo');
  }

  /// POST /publicacoes/{id}/arquivar — tira uma aprovada do catálogo (motivo obrigatório).
  Future<Publicacao> arquivarPublicacao(int id, String motivo) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$id/arquivar');
    return Publicacao.fromJson(decodificarResposta(await _http.post(uri, body: {'motivo': motivo}), 'arquivar publicação'));
  }

  /// POST /publicacoes/{id}/desarquivar — volta a "aprovado" e reaparece no catálogo.
  Future<Publicacao> desarquivarPublicacao(int id) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$id/desarquivar');
    return Publicacao.fromJson(decodificarResposta(await _http.post(uri), 'desarquivar publicação'));
  }

  /// DELETE /publicacoes/{id} — exclui de vez (descartar = excluir, sem registro).
  Future<void> excluirPublicacao(int id) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$id');
    decodificarResposta(await _http.delete(uri), 'excluir publicação');
  }

  Future<Publicacao> submeterParaRevisao(int id) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$id/submeter');
    final response = await _http.post(uri);

    if (response.statusCode == 200) {
      return Publicacao.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? "Erro ao submeter publicação.");
    }
  }

  Future<Publicacao> avaliarPublicacao({
    required int id,
    required String acao,
    required String parecer,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/publicacoes/$id/avaliar');
    final payload = {
      'acao': acao,
      'parecer': parecer,
    };

    final response = await _http.post(uri, body: payload);

    if (response.statusCode == 200) {
      return Publicacao.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? "Erro ao avaliar publicação.");
    }
  }
}