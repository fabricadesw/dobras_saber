import 'package:flutter/material.dart';
import '../core/api_resposta.dart';
import '../models/publicacao.dart';
import '../services/publicacao_service.dart';

class PublicacaoProvider extends ChangeNotifier {
  final PublicacaoService _publicacaoService = PublicacaoService();

  List<Publicacao> _publicacoes = [];
  bool _carregando = false;
  String? _erro;

  List<Publicacao> get publicacoes => _publicacoes;
  bool get carregando => _carregando;
  String? get erro => _erro;

  // --- CARREGAR LISTA ---
  EscopoPublicacoes _escopo = EscopoPublicacoes.publico;

  Future<void> carregarPublicacoes({
    String? busca,
    String? status,
    EscopoPublicacoes? escopo,
  }) async {
    // Guarda o último escopo usado para que os recarregamentos após
    // criar/avaliar/submeter continuem na mesma listagem.
    if (escopo != null) _escopo = escopo;
    _carregando = true;
    _erro = null;
    notifyListeners();

    try {
      final dados = await _publicacaoService.listarPublicacoes(
        busca: busca,
        status: status,
        escopo: _escopo,
      );
      _publicacoes = dados;
    } catch (e) {
      _erro = mensagemDeErro(e);
      _publicacoes = [];
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  // --- CRIAR PUBLICAÇÃO ---
  Future<bool> criarPublicacao({
    required String titulo,
    String? resumo,
    required String conteudo,
    int? categoriaId,
    int? projetoId,
  }) async {
    _carregando = true;
    _erro = null;
    notifyListeners();

    try {
      await _publicacaoService.criarPublicacao(
        titulo: titulo,
        resumo: resumo,
        conteudo: conteudo,
        categoriaId: categoriaId,
        projetoId: projetoId,
      );
      await carregarPublicacoes();
      return true;
    } catch (e) {
      _erro = mensagemDeErro(e);
      return false;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  // --- AVALIAR PUBLICAÇÃO ---
  Future<bool> avaliarPublicacao(int id, String acao, String parecer) async {
    _carregando = true;
    _erro = null;
    notifyListeners();

    try {
      await _publicacaoService.avaliarPublicacao(
        id: id,
        acao: acao,
        parecer: parecer,
      );
      await carregarPublicacoes();
      return true;
    } catch (e) {
      _erro = mensagemDeErro(e);
      return false;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  // --- SUBMETER PUBLICAÇÃO ---
  Future<bool> submeterPublicacao(int id) async {
    _carregando = true;
    _erro = null;
    notifyListeners();

    try {
      await _publicacaoService.submeterParaRevisao(id);
      await carregarPublicacoes();
      return true;
    } catch (e) {
      _erro = mensagemDeErro(e);
      return false;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }
}