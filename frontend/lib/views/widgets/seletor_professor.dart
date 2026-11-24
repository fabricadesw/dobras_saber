import 'package:flutter/material.dart';
import '../../core/api_resposta.dart';
import '../../core/app_colors.dart';
import '../../models/usuario.dart';
import '../../services/usuario_service.dart';
import '../../core/app_fonte.dart';

/// Abre uma caixa para escolher um professor ativo (coordenador ou colaborador
/// de projeto). Devolve o professor escolhido, ou null se o usuário cancelar.
///
/// [excluirIds]: professores que não podem ser escolhidos (ex.: quem já está na equipe).
Future<Usuario?> escolherProfessor(
  BuildContext context, {
  String titulo = 'Escolher professor',
  Set<int> excluirIds = const {},
}) {
  return showDialog<Usuario>(
    context: context,
    builder: (_) => _DialogoProfessor(titulo: titulo, excluirIds: excluirIds),
  );
}

class _DialogoProfessor extends StatefulWidget {
  final String titulo;
  final Set<int> excluirIds;

  const _DialogoProfessor({required this.titulo, required this.excluirIds});

  @override
  State<_DialogoProfessor> createState() => _DialogoProfessorState();
}

class _DialogoProfessorState extends State<_DialogoProfessor> {
  final _service = UsuarioService();
  final _busca = TextEditingController();
  List<Usuario> _professores = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final lista = await _service.listarProfessores();
      if (!mounted) return;
      setState(() {
        _professores = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = mensagemDeErro(e);
        _carregando = false;
      });
    }
  }

  List<Usuario> get _filtrados {
    final termo = _busca.text.trim().toLowerCase();
    return _professores.where((p) {
      if (widget.excluirIds.contains(p.id)) return false;
      return termo.isEmpty || p.nome.toLowerCase().contains(termo) || p.email.toLowerCase().contains(termo);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 440,
        height: 380,
        child: Column(
          children: [
            TextField(
              controller: _busca,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Buscar por nome ou e-mail',
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: _lista()),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      ],
    );
  }

  Widget _lista() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator(color: AppColors.greenPrimary));
    }
    if (_erro != null) {
      return Center(child: Text(_erro!, textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade700)));
    }
    final lista = _filtrados;
    if (lista.isEmpty) {
      return const Center(
        child: Text('Nenhum professor disponível.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return ListView.separated(
      itemCount: lista.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final p = lista[i];
        return ListTile(
          dense: true,
          leading: const CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.greenLight,
            child: Icon(Icons.person_outline, size: 18, color: AppColors.greenDark),
          ),
          title: Text(p.nome),
          subtitle: Text(p.email, style: const TextStyle(fontSize: AppFonte.legenda)),
          onTap: () => Navigator.pop(context, p),
        );
      },
    );
  }
}
