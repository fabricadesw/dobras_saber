import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_resposta.dart';
import '../../core/app_colors.dart';
import '../../models/categoria.dart';
import '../../models/projeto.dart';
import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../services/categoria_service.dart';
import '../../services/projeto_service.dart';
import '../widgets/seletor_area.dart';
import '../widgets/seletor_professor.dart';
import '../../core/app_fonte.dart';
import '../../core/app_layout.dart';

/// Gestão de projetos (administrador e professor).
/// - Listar, buscar, filtrar e criar: admin e professor (quem cria vira o coordenador;
///   o admin escolhe o coordenador)
/// - Editar e gerenciar colaboradores: coordenador do projeto e admin
/// - Trocar o coordenador: só admin (o anterior sai da equipe)
/// - Arquivar / desarquivar: coordenador e admin. Arquivado = congelado (sem edição,
///   sem publicações novas); as publicações aprovadas continuam no catálogo.
/// - Excluir: só administrador (e só projetos sem publicações — RN-01)
/// - Classificação obrigatória: tipo (Ensino, Pesquisa, Extensão, Indissociável)
///   + área do conhecimento do CNPq até o último nível disponível
class ProjetosScreen extends StatefulWidget {
  final bool podeExcluir;

  const ProjetosScreen({super.key, this.podeExcluir = false});

  @override
  State<ProjetosScreen> createState() => _ProjetosScreenState();
}

class _ProjetosScreenState extends State<ProjetosScreen> {
  final _service = ProjetoService();
  final _categoriaService = CategoriaService();
  final _buscaController = TextEditingController();

  List<Projeto> _projetos = [];
  bool _carregando = true;
  String? _erro;
  String? _statusFiltro;
  final Set<int> _excluindo = {};

  // Tipos de projeto (as categorias cadastradas: Ensino, Pesquisa, Extensão, Indissociável)
  List<Categoria> _tipos = [];
  int? _tipoFiltro;
  bool _somentePendentes = false;
  bool _somenteMeus = false;
  bool _somenteSemCoordenador = false;
  bool _somenteArquivados = false; // arquivados ficam escondidos, a não ser com este filtro

  AuthProvider get _auth => context.read<AuthProvider>();

  /// Editar o projeto e gerenciar a equipe: coordenador ou admin.
  bool _podeGerir(Projeto p) => _auth.isAdmin || p.ehCoordenador(_auth.usuarioId);

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final resultados = await Future.wait([
        _service.listarProjetos(incluirArquivados: true),
        _categoriaService.listarCategorias(),
      ]);
      final lista = resultados[0] as List<Projeto>;
      final tipos = resultados[1] as List<Categoria>;
      // Em andamento primeiro; dentro de cada status, ordem alfabética
      const ordem = {'em_andamento': 0, 'concluido': 1, 'cancelado': 2};
      lista.sort((a, b) {
        final s = (ordem[a.status] ?? 9).compareTo(ordem[b.status] ?? 9);
        return s != 0 ? s : a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
      });
      if (!mounted) return;
      setState(() {
        _projetos = lista;
        _tipos = tipos;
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

  List<Projeto> get _filtrados {
    final termo = _buscaController.text.trim().toLowerCase();
    return _projetos.where((p) {
      final bateStatus = _statusFiltro == null || p.status == _statusFiltro;
      final bateTipo = _tipoFiltro == null || p.categoriaId == _tipoFiltro;
      final batePendente = !_somentePendentes || !p.classificacaoCompleta;
      final bateMeus = !_somenteMeus || p.ehMembro(_auth.usuarioId);
      final bateSemCoord = !_somenteSemCoordenador || p.semCoordenador;
      final bateArquivo = _somenteArquivados ? p.arquivado : !p.arquivado;
      final bateBusca = termo.isEmpty ||
          p.nome.toLowerCase().contains(termo) ||
          (p.descricao ?? '').toLowerCase().contains(termo) ||
          p.areaTexto.toLowerCase().contains(termo); // busca também pela área (ex.: "educação")
      final bateEquipe = p.coordenador?.nome.toLowerCase().contains(termo) == true ||
          p.colaboradores.any((c) => c.nome.toLowerCase().contains(termo));
      return bateStatus && bateTipo && batePendente && bateMeus && bateSemCoord && bateArquivo &&
          (bateBusca || bateEquipe);
    }).toList();
  }

  void _avisar(String texto, {bool erro = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          backgroundColor: erro ? Colors.red.shade700 : AppColors.greenDark,
        ),
      );
  }

  Future<void> _abrirFormulario({Projeto? projeto}) async {
    final salvo = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormularioProjeto(
        service: _service,
        projeto: projeto,
        tipos: _tipos,
        escolheCoordenador: _auth.isAdmin, // o professor que cria já é o coordenador
      ),
    );
    if (salvo == true && mounted) {
      _avisar(projeto == null ? 'Projeto criado.' : 'Projeto atualizado.');
      _carregar();
    }
  }

  Future<void> _abrirEquipe(Projeto p) async {
    final alterou = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoEquipe(service: _service, projeto: p, isAdmin: _auth.isAdmin),
    );
    if (alterou == true && mounted) _carregar();
  }

  Future<void> _arquivar(Projeto p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Arquivar projeto'),
        content: Text(
          'Arquivar "${p.nome}"?\n\n'
          'O projeto ficará congelado: não poderá ser editado, nem mudar a equipe, nem receber '
          'publicações novas, e as publicações dele também não poderão ser alteradas.\n\n'
          'As publicações aprovadas continuam visíveis no catálogo público.\n\n'
          'Você pode desarquivar quando precisar; o projeto volta à situação atual '
          '(${Projeto.rotuloStatus(p.status)}).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.archive_outlined, size: 18),
            label: const Text('Arquivar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _service.arquivarProjeto(p.id);
      if (!mounted) return;
      _avisar('Projeto "${p.nome}" arquivado.');
      _carregar();
    } catch (e) {
      if (!mounted) return;
      // A recusa traz a lista de publicações em andamento: mostra num diálogo para dar para ler tudo
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Não foi possível arquivar'),
          content: SizedBox(width: 480, child: Text(mensagemDeErro(e))),
          actions: [ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendi'))],
        ),
      );
    }
  }

  Future<void> _desarquivar(Projeto p) async {
    try {
      final atualizado = await _service.desarquivarProjeto(p.id);
      if (!mounted) return;
      _avisar('Projeto "${p.nome}" desarquivado (${Projeto.rotuloStatus(atualizado.status)}).');
      setState(() => _somenteArquivados = false);
      _carregar();
    } catch (e) {
      if (mounted) _avisar(mensagemDeErro(e), erro: true);
    }
  }

  Future<void> _excluir(Projeto p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir projeto'),
        content: Text(
          'Excluir o projeto "${p.nome}"? Esta ação não pode ser desfeita.\n\n'
          'Projetos com publicações não podem ser excluídos; nesse caso, altere o status para '
          '"Concluído" ou "Cancelado".',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _excluindo.add(p.id));
    try {
      await _service.excluirProjeto(p.id);
      if (!mounted) return;
      _avisar('Projeto "${p.nome}" excluído.');
      await _carregar();
    } catch (e) {
      if (mounted) _avisar(mensagemDeErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _excluindo.remove(p.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Projetos',
                      style: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _abrirFormulario(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Novo projeto'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Todo produto publicado fica vinculado a um projeto de origem.',
                style: TextStyle(fontSize: AppFonte.secundario, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              if (_qtdPendentes > 0 && !_somentePendentes) ...[
                _avisoPendentes(),
                const SizedBox(height: 12),
              ],
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 320,
                    child: TextField(
                      controller: _buscaController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Buscar por nome, área ou professor',
                        prefixIcon: const Icon(Icons.search, size: 20),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: DropdownButtonFormField<int?>(
                      value: _tipos.any((t) => t.id == _tipoFiltro) ? _tipoFiltro : null,
                      isDense: true,
                      isExpanded: true, // corta com "…" em vez de estourar (RNF-02)
                      decoration: InputDecoration(
                        labelText: 'Tipo',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Todos')),
                        for (final t in _tipos)
                          DropdownMenuItem<int?>(value: t.id, child: Text(t.nome, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _tipoFiltro = v),
                    ),
                  ),
                  // Situação do projeto como lista, igual à de Tipo (D6, P10)
                  SizedBox(
                    width: 200,
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('situacao-$_statusFiltro'),
                      initialValue: _statusFiltro,
                      isDense: true,
                      // Ocupa a largura da caixa e corta com "…" se o texto não couber (sem estouro)
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Situação', isDense: true),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('Todas')),
                        for (final e in Projeto.statusDisponiveis.entries)
                          DropdownMenuItem<String?>(
                            value: e.key,
                            child: Text(e.value, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) => setState(() => _statusFiltro = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Atalhos para recortes da lista (pendências e arquivo), separados da situação (D6, P10)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Mostrar só:',
                    style: TextStyle(fontSize: AppFonte.secundario, color: AppColors.textSecondary),
                  ),
                  FilterChip(
                    label: const Text('Classificação pendente'),
                    selected: _somentePendentes,
                    onSelected: (v) => setState(() => _somentePendentes = v),
                  ),
                  if (context.watch<AuthProvider>().isProfessor)
                    FilterChip(
                      label: const Text('Meus projetos'),
                      selected: _somenteMeus,
                      onSelected: (v) => setState(() => _somenteMeus = v),
                    ),
                  FilterChip(
                    label: Text('Sem coordenador ($_qtdSemCoordenador)'),
                    selected: _somenteSemCoordenador,
                    onSelected: (v) => setState(() => _somenteSemCoordenador = v),
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.archive_outlined, size: 16),
                    label: Text('Arquivados ($_qtdArquivados)'),
                    selected: _somenteArquivados,
                    onSelected: (v) => setState(() => _somenteArquivados = v),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(child: _conteudo()),
      ],
    );
  }

  // Os avisos e contadores consideram só os projetos ativos (não arquivados)
  int get _qtdPendentes => _projetos.where((p) => !p.arquivado && !p.classificacaoCompleta).length;
  int get _qtdSemCoordenador => _projetos.where((p) => !p.arquivado && p.semCoordenador).length;
  int get _qtdArquivados => _projetos.where((p) => p.arquivado).length;

  Widget _avisoPendentes() {
    final n = _qtdPendentes;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.submetido.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.submetido.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.rule_folder_outlined, color: AppColors.submetido, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              n == 1
                  ? '1 projeto sem classificação completa (tipo e área do conhecimento)'
                  : '$n projetos sem classificação completa (tipo e área do conhecimento)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _somentePendentes = true),
            child: const Text('Ver pendentes'),
          ),
        ],
      ),
    );
  }

  Widget _conteudo() {
    if (_carregando && _projetos.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.greenPrimary));
    }
    if (_erro != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text(_erro!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _carregar,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    final lista = _filtrados;
    if (lista.isEmpty) {
      return Center(
        child: Text(
          _projetos.isEmpty ? 'Nenhum projeto cadastrado ainda.' : 'Nenhum projeto encontrado.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView.separated(
        padding: EdgeInsets.all(AppLayout.margem(context)),
        itemCount: lista.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) => _linha(lista[i]),
      ),
    );
  }

  Widget _linha(Projeto p) {
    final excluindo = _excluindo.contains(p.id);
    final cor = _corStatus(p.status);
    // Celular (RNF-02): sem o ícone de pasta e com a situação junto das etiquetas,
    // para o nome e as etiquetas terem a largura toda
    final celular = AppLayout.ehCelular(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          if (!celular) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.folder_outlined, color: AppColors.greenDark, size: 20),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nome, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                if ((p.descricao ?? '').trim().isNotEmpty)
                  Text(
                    p.descricao!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (celular) _etiqueta(Projeto.rotuloStatus(p.status), cor),
                    if (p.categoriaNome != null) _etiqueta(p.categoriaNome!, const Color(0xFF1E56A0)),
                    if (!p.classificacaoCompleta) _etiqueta('Classificação pendente', AppColors.submetido),
                    if (p.arquivado) _etiqueta('Arquivado', AppColors.rascunho),
                    if (p.semCoordenador) _etiqueta('Sem coordenador', AppColors.submetido),
                    if (p.areaCaminho.isNotEmpty)
                      Text(
                        p.areaTexto,
                        style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                      ),
                  ],
                ),
                if (p.coordenador != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          p.colaboradores.isEmpty
                              ? 'Coordenador: ${p.coordenador!.nome}'
                              : 'Coordenador: ${p.coordenador!.nome} · '
                                  '${p.colaboradores.length} colaborador${p.colaboradores.length == 1 ? '' : 'es'}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!celular) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: cor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                Projeto.rotuloStatus(p.status),
                style: TextStyle(fontSize: AppFonte.legenda, fontWeight: FontWeight.bold, color: cor),
              ),
            ),
          ],
          const SizedBox(width: 8),
          if (excluindo)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.greenPrimary),
              ),
            )
          // Celular (P09): os ícones viram um menu "⋮" com as ações escritas — no toque a dica
          // (tooltip) dos ícones não aparece. Mesmas regras de quem vê cada ação.
          else if (AppLayout.ehCelular(context))
            _menuAcoes(p)
          else ...[
            if (_podeGerir(p) && p.arquivado)
              IconButton(
                tooltip: 'Desarquivar',
                icon: const Icon(Icons.unarchive_outlined, size: 20),
                onPressed: () => _desarquivar(p),
              )
            else if (_podeGerir(p)) ...[
              IconButton(
                tooltip: 'Equipe',
                icon: const Icon(Icons.groups_outlined, size: 20),
                onPressed: () => _abrirEquipe(p),
              ),
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => _abrirFormulario(projeto: p),
              ),
              IconButton(
                tooltip: 'Arquivar',
                icon: const Icon(Icons.archive_outlined, size: 20),
                onPressed: () => _arquivar(p),
              ),
            ],
            if (widget.podeExcluir)
              IconButton(
                tooltip: 'Excluir',
                icon: Icon(Icons.delete_outline, size: 20, color: Colors.red.shade700),
                onPressed: () => _excluir(p),
              ),
          ],
        ],
      ),
    );
  }

  Widget _menuAcoes(Projeto p) {
    final gerir = _podeGerir(p);
    final itens = <PopupMenuEntry<String>>[
      if (gerir && p.arquivado)
        const PopupMenuItem(
          value: 'desarquivar',
          child: ListTile(leading: Icon(Icons.unarchive_outlined), title: Text('Desarquivar')),
        )
      else if (gerir) ...[
        const PopupMenuItem(
          value: 'equipe',
          child: ListTile(leading: Icon(Icons.groups_outlined), title: Text('Equipe')),
        ),
        const PopupMenuItem(
          value: 'editar',
          child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Editar')),
        ),
        const PopupMenuItem(
          value: 'arquivar',
          child: ListTile(leading: Icon(Icons.archive_outlined), title: Text('Arquivar')),
        ),
      ],
      if (widget.podeExcluir)
        PopupMenuItem(
          value: 'excluir',
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red.shade700),
            title: Text('Excluir', style: TextStyle(color: Colors.red.shade700)),
          ),
        ),
    ];
    if (itens.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: 'Ações do projeto ${p.nome}',
      icon: const Icon(Icons.more_vert),
      itemBuilder: (_) => itens,
      onSelected: (acao) {
        switch (acao) {
          case 'desarquivar':
            _desarquivar(p);
          case 'equipe':
            _abrirEquipe(p);
          case 'editar':
            _abrirFormulario(projeto: p);
          case 'arquivar':
            _arquivar(p);
          case 'excluir':
            _excluir(p);
        }
      },
    );
  }

  static Widget _etiqueta(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(texto, style: TextStyle(fontSize: AppFonte.legenda, fontWeight: FontWeight.bold, color: cor)),
    );
  }

  static Color _corStatus(String status) {
    switch (status) {
      case 'em_andamento':
        return AppColors.aprovado;
      case 'concluido':
        return const Color(0xFF1E56A0);
      default:
        return AppColors.rascunho;
    }
  }
}

/// Diálogo de criar/editar projeto.
class _FormularioProjeto extends StatefulWidget {
  final ProjetoService service;
  final Projeto? projeto; // nulo = novo projeto
  final List<Categoria> tipos;
  final bool escolheCoordenador; // admin criando projeto: precisa indicar o coordenador

  const _FormularioProjeto({
    required this.service,
    this.projeto,
    required this.tipos,
    this.escolheCoordenador = false,
  });

  @override
  State<_FormularioProjeto> createState() => _FormularioProjetoState();
}

class _FormularioProjetoState extends State<_FormularioProjeto> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _descricao;
  late String _status;
  bool _salvando = false;
  String? _erro;

  // Classificação
  int? _tipoId;
  String? _areaCodigo; // só é preenchido quando a área chega ao último nível disponível
  bool _tentouSalvar = false;

  // Coordenador (só quando o admin cria um projeto)
  Usuario? _coordenador;

  bool get _novo => widget.projeto == null;
  bool get _pedeCoordenador => _novo && widget.escolheCoordenador;

  Future<void> _escolherCoordenador() async {
    final escolhido = await escolherProfessor(context, titulo: 'Coordenador do projeto');
    if (escolhido != null && mounted) setState(() => _coordenador = escolhido);
  }

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(text: widget.projeto?.nome ?? '');
    _descricao = TextEditingController(text: widget.projeto?.descricao ?? '');
    final atual = widget.projeto?.status ?? 'em_andamento';
    _status = Projeto.statusDisponiveis.containsKey(atual) ? atual : 'em_andamento';
    final p = widget.projeto;
    _tipoId = widget.tipos.any((t) => t.id == p?.categoriaId) ? p?.categoriaId : null;
    _areaCodigo = (p != null && p.classificacaoCompleta) ? p.areaCodigo : null;
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    setState(() => _tentouSalvar = true);
    final formOk = _formKey.currentState!.validate();
    if (!formOk || _tipoId == null || _areaCodigo == null) return;
    if (_pedeCoordenador && _coordenador == null) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final nome = _nome.text.trim();
    final descricao = _descricao.text.trim().isEmpty ? null : _descricao.text.trim();
    try {
      if (_novo) {
        await widget.service.criarProjeto(
          nome,
          descricao,
          status: _status,
          categoriaId: _tipoId!,
          areaCodigo: _areaCodigo!,
          coordenadorId: _pedeCoordenador ? _coordenador!.id : null,
        );
      } else {
        await widget.service.atualizarProjeto(
          widget.projeto!.id,
          nome: nome,
          descricao: descricao,
          status: _status,
          categoriaId: _tipoId!,
          areaCodigo: _areaCodigo!,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = mensagemDeErro(e);
          _salvando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_novo ? 'Novo projeto' : 'Editar projeto'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nome,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Nome do projeto *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descricao,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Descrição (opcional)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _status,
                  decoration: const InputDecoration(labelText: 'Situação'),
                  items: [
                    for (final e in Projeto.statusDisponiveis.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? _status),
                ),
                if (_pedeCoordenador) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _salvando ? null : _escolherCoordenador,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Coordenador *',
                        errorText: _tentouSalvar && _coordenador == null ? 'Escolha o professor coordenador' : null,
                        suffixIcon: const Icon(Icons.person_search_outlined),
                      ),
                      child: Text(
                        _coordenador == null ? 'Escolher professor' : '${_coordenador!.nome} (${_coordenador!.email})',
                        style: TextStyle(color: _coordenador == null ? AppColors.textSecondary : null),
                      ),
                    ),
                  ),
                ] else if (_novo) ...[
                  const SizedBox(height: 8),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Você será o coordenador deste projeto e poderá adicionar colaboradores depois.',
                      style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                // ---------------- Classificação (obrigatória) ----------------
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Classificação', style: TextStyle(fontSize: AppFonte.corpo, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 4),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Tipo do projeto e área do conhecimento (tabela do CNPq), até o último nível disponível.',
                    style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                  ),
                ),
                if (widget.projeto != null && !widget.projeto!.classificacaoCompleta) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.submetido.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Este projeto foi criado antes da classificação. Complete o tipo e a área para salvar.',
                      style: TextStyle(fontSize: AppFonte.legenda),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: _tipoId,
                  decoration: const InputDecoration(labelText: 'Tipo *'),
                  items: [
                    for (final t in widget.tipos) DropdownMenuItem(value: t.id, child: Text(t.nome)),
                  ],
                  validator: (v) => v == null ? 'Escolha o tipo do projeto' : null,
                  onChanged: _salvando ? null : (v) => setState(() => _tipoId = v),
                ),
                if (widget.tipos.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Nenhum tipo cadastrado. Cadastre Ensino, Pesquisa, Extensão e Indissociável em Categorias.',
                      style: TextStyle(fontSize: AppFonte.legenda, color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 12),
                SeletorArea(
                  // Só reaproveita o caminho salvo se a classificação estiver completa
                  caminhoInicial: (widget.projeto?.classificacaoCompleta ?? false)
                      ? widget.projeto!.areaCaminho
                      : const [],
                  exibirErro: _tentouSalvar,
                  habilitado: !_salvando,
                  onChanged: (codigo) => setState(() => _areaCodigo = codigo),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 12),
                  Text(_erro!, style: TextStyle(color: Colors.red.shade700)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _salvando ? null : _salvar,
          child: _salvando
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_novo ? 'Criar' : 'Salvar'),
        ),
      ],
    );
  }
}


/// Diálogo da equipe do projeto: coordenador e professores colaboradores.
/// Coordenador e admin adicionam/removem colaboradores; só o admin troca o coordenador.
class _DialogoEquipe extends StatefulWidget {
  final ProjetoService service;
  final Projeto projeto;
  final bool isAdmin;

  const _DialogoEquipe({required this.service, required this.projeto, required this.isAdmin});

  @override
  State<_DialogoEquipe> createState() => _DialogoEquipeState();
}

class _DialogoEquipeState extends State<_DialogoEquipe> {
  late Projeto _projeto;
  bool _ocupado = false;
  bool _alterou = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _projeto = widget.projeto;
  }

  Set<int> get _idsDaEquipe => {
        if (_projeto.coordenador != null) _projeto.coordenador!.id,
        ..._projeto.colaboradores.map((c) => c.id),
      };

  Future<void> _executar(Future<Projeto> Function() acao) async {
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final atualizado = await acao();
      if (!mounted) return;
      setState(() {
        _projeto = atualizado;
        _alterou = true;
        _ocupado = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = mensagemDeErro(e);
        _ocupado = false;
      });
    }
  }

  Future<void> _adicionar() async {
    final prof = await escolherProfessor(context, titulo: 'Adicionar colaborador', excluirIds: _idsDaEquipe);
    if (prof == null || !mounted) return;
    await _executar(() => widget.service.adicionarColaborador(_projeto.id, prof.id));
  }

  Future<void> _remover(ProfessorResumo prof) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover colaborador'),
        content: Text('Remover ${prof.nome} da equipe de "${_projeto.nome}"?\n\n'
            'Ele deixa de avaliar e editar as publicações deste projeto.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remover')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _executar(() => widget.service.removerColaborador(_projeto.id, prof.id));
  }

  Future<void> _trocarCoordenador() async {
    final atual = _projeto.coordenador;
    final novo = await escolherProfessor(
      context,
      titulo: atual == null ? 'Definir coordenador' : 'Trocar coordenador',
      excluirIds: {if (atual != null) atual.id},
    );
    if (novo == null || !mounted) return;
    if (atual != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Trocar coordenador'),
          content: Text('${novo.nome} passa a coordenar "${_projeto.nome}".\n\n'
              '${atual.nome} sairá da equipe (pode ser adicionado de novo como colaborador).'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmar')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    await _executar(() => widget.service.trocarCoordenador(_projeto.id, novo.id));
  }

  @override
  Widget build(BuildContext context) {
    final coord = _projeto.coordenador;
    return AlertDialog(
      title: Text('Equipe — ${_projeto.nome}', maxLines: 2, overflow: TextOverflow.ellipsis),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('COORDENADOR',
                  style: TextStyle(fontSize: AppFonte.legenda, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(
                  coord == null ? Icons.warning_amber : Icons.star_outline,
                  color: coord == null ? AppColors.submetido : AppColors.greenDark,
                ),
                title: Text(coord?.nome ?? 'Sem coordenador'),
                subtitle: coord == null
                    ? const Text('Enquanto não houver coordenador, qualquer professor pode avaliar as publicações.')
                    : null,
                trailing: widget.isAdmin
                    ? TextButton(
                        onPressed: _ocupado ? null : _trocarCoordenador,
                        child: Text(coord == null ? 'Definir' : 'Trocar'),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text('PROFESSORES COLABORADORES',
                        style: TextStyle(fontSize: AppFonte.legenda, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  ),
                  TextButton.icon(
                    onPressed: _ocupado ? null : _adicionar,
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: const Text('Adicionar'),
                  ),
                ],
              ),
              if (_projeto.colaboradores.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Nenhum colaborador.', style: TextStyle(color: AppColors.textSecondary)),
                ),
              for (final c in _projeto.colaboradores)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.person_outline),
                  title: Text(c.nome),
                  trailing: IconButton(
                    tooltip: 'Remover da equipe',
                    icon: Icon(Icons.remove_circle_outline, color: Colors.red.shade700),
                    onPressed: _ocupado ? null : () => _remover(c),
                  ),
                ),
              if (_ocupado)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(color: AppColors.greenPrimary),
                ),
              if (_erro != null) ...[
                const SizedBox(height: 12),
                Text(_erro!, style: TextStyle(color: Colors.red.shade700)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: _ocupado ? null : () => Navigator.pop(context, _alterou),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
