import 'package:flutter/material.dart';
import '../../core/api_resposta.dart';
import '../../core/app_colors.dart';
import '../../models/area_conhecimento.dart';
import '../../services/area_service.dart';
import '../../core/app_fonte.dart';

/// Seletor em cascata das Áreas do Conhecimento do CNPq:
/// Grande área → Área → Subárea → Especialidade.
///
/// Cada campo só aparece depois que o anterior é escolhido, e só se aquele
/// ramo tiver o nível seguinte. A classificação termina no último nível
/// disponível (ex.: "Educação Física" não tem subáreas: termina na Área).
///
/// [onChanged] recebe o código final quando a classificação está completa,
/// ou null enquanto estiver incompleta.
class SeletorArea extends StatefulWidget {
  /// Caminho já salvo (ao editar um projeto). Vazio = começar do zero.
  final List<AreaConhecimento> caminhoInicial;
  final ValueChanged<String?> onChanged;

  /// Mostra a mensagem de "classificação incompleta" (ex.: ao tentar salvar).
  final bool exibirErro;
  final bool habilitado;

  const SeletorArea({
    super.key,
    this.caminhoInicial = const [],
    required this.onChanged,
    this.exibirErro = false,
    this.habilitado = true,
  });

  @override
  State<SeletorArea> createState() => _SeletorAreaState();
}

class _SeletorAreaState extends State<SeletorArea> {
  final _service = AreaService();

  // Índice 0..3 = níveis 1..4
  final List<AreaConhecimento?> _selecionados = List.filled(4, null);
  final List<List<AreaConhecimento>> _opcoes = List.generate(4, (_) => []);
  final List<bool> _carregando = List.filled(4, false);
  String? _erroCarga;

  @override
  void initState() {
    super.initState();
    // Carrega depois do primeiro desenho (evita setState durante a criação do widget)
    WidgetsBinding.instance.addPostFrameCallback((_) => _iniciar());
  }

  Future<void> _iniciar() async {
    await _carregarNivel(0, null);
    // Ao editar: refaz a cascata a partir do caminho salvo
    final caminho = widget.caminhoInicial;
    for (var i = 0; i < caminho.length && i < 4; i++) {
      _selecionados[i] = caminho[i];
      final ehUltimo = i == caminho.length - 1;
      if (!ehUltimo && i + 1 < 4) {
        await _carregarNivel(i + 1, caminho[i].codigo);
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _carregarNivel(int indice, String? pai) async {
    setState(() {
      _carregando[indice] = true;
      _erroCarga = null;
    });
    try {
      final itens = await _service.listar(pai: pai);
      if (!mounted) return;
      setState(() => _opcoes[indice] = itens);
    } catch (e) {
      if (mounted) setState(() => _erroCarga = mensagemDeErro(e));
    } finally {
      if (mounted) setState(() => _carregando[indice] = false);
    }
  }

  Future<void> _escolher(int indice, String? codigo) async {
    if (codigo == null) return;
    final area = _opcoes[indice].firstWhere((a) => a.codigo == codigo);
    setState(() {
      _selecionados[indice] = area;
      // Mudou um nível: tudo abaixo dele é descartado
      for (var j = indice + 1; j < 4; j++) {
        _selecionados[j] = null;
        _opcoes[j] = [];
      }
    });
    widget.onChanged(area.folha ? area.codigo : null);
    if (!area.folha && indice + 1 < 4) {
      await _carregarNivel(indice + 1, area.codigo);
    }
  }

  /// Último item escolhido (ou null).
  AreaConhecimento? get _ultimo {
    for (var i = 3; i >= 0; i--) {
      if (_selecionados[i] != null) return _selecionados[i];
    }
    return null;
  }

  bool get _completo => _ultimo?.folha == true;

  /// Um nível aparece quando é o primeiro ou quando o anterior foi escolhido e tem subdivisões.
  bool _visivel(int indice) {
    if (indice == 0) return true;
    final anterior = _selecionados[indice - 1];
    return anterior != null && !anterior.folha;
  }

  @override
  Widget build(BuildContext context) {
    final ultimo = _ultimo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < 4; i++)
          if (_visivel(i)) ...[
            _campo(i),
            const SizedBox(height: 12),
          ],
        if (_erroCarga != null)
          Text(_erroCarga!, style: TextStyle(color: Colors.red.shade700, fontSize: AppFonte.legenda)),
        if (_completo)
          Row(
            children: [
              const Icon(Icons.check_circle_outline, size: 16, color: AppColors.aprovado),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ultimo!.nivel < 4
                      ? 'Classificação completa — "${ultimo.nome}" não possui subdivisões no CNPq.'
                      : 'Classificação completa.',
                  style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.aprovado),
                ),
              ),
            ],
          )
        else if (widget.exibirErro)
          Text(
            ultimo == null
                ? 'Escolha a grande área do conhecimento.'
                : 'Classificação incompleta: escolha a ${AreaConhecimento.nomesNiveis[ultimo.nivel].toLowerCase()}.',
            style: TextStyle(fontSize: AppFonte.legenda, color: Colors.red.shade700),
          ),
      ],
    );
  }

  Widget _campo(int i) {
    final rotulo = '${AreaConhecimento.nomesNiveis[i]} *';
    final opcoes = _opcoes[i];
    final selecionado = _selecionados[i];
    // O valor só é passado se estiver na lista (as opções chegam depois do primeiro desenho)
    final valor = selecionado != null && opcoes.any((a) => a.codigo == selecionado.codigo)
        ? selecionado.codigo
        : null;

    return DropdownButtonFormField<String>(
      // A chave muda junto com o pai: força o campo a recomeçar quando o nível acima muda
      key: ValueKey('nivel-$i-${i == 0 ? '' : _selecionados[i - 1]?.codigo}'),
      value: valor,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: rotulo,
        suffixIcon: _carregando[i]
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : null,
      ),
      items: [
        for (final a in opcoes)
          DropdownMenuItem(
            value: a.codigo,
            child: Text(a.nome, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (!widget.habilitado || _carregando[i]) ? null : (codigo) => _escolher(i, codigo),
    );
  }
}
