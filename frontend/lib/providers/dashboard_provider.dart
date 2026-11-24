import 'package:flutter/material.dart';
import '../core/api_resposta.dart';
import '../models/publicacao.dart';
import '../services/dashboard_service.dart';

class DashboardProvider extends ChangeNotifier {
  final DashboardService _service = DashboardService();

  Map<String, dynamic>? _estatisticas;
  List<Publicacao> _pendentes = [];
  bool _carregando = false;
  String? _erro;

  Map<String, dynamic>? get estatisticas => _estatisticas;
  List<Publicacao> get pendentes => _pendentes;
  bool get carregando => _carregando;
  String? get erro => _erro;

  /// Lê um número inteiro das estatísticas (0 se ausente).
  int numero(String chave) => (_estatisticas?[chave] as num?)?.toInt() ?? 0;

  /// Quantidade de publicações em um status (rascunho, submetido, em_correcao, aprovado).
  int porStatus(String status) {
    final mapa = _estatisticas?['publicacoes_por_status'];
    if (mapa is Map) return (mapa[status] as num?)?.toInt() ?? 0;
    return 0;
  }

  double get espacoMb => (_estatisticas?['espaco_armazenamento_mb'] as num?)?.toDouble() ?? 0;

  Future<void> carregarDashboard() async {
    _carregando = true;
    _erro = null;
    notifyListeners();

    try {
      // As duas chamadas são independentes: dispara em paralelo
      final resultados = await Future.wait([
        _service.obterEstatisticas(),
        _service.listarPendentes(),
      ]);
      _estatisticas = resultados[0] as Map<String, dynamic>;
      _pendentes = resultados[1] as List<Publicacao>;
    } catch (e) {
      _erro = mensagemDeErro(e);
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }
}
