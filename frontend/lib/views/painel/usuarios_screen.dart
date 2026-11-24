import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_resposta.dart';
import '../../core/app_colors.dart';
import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../services/usuario_service.dart';
import '../../core/app_fonte.dart';
import '../../core/app_layout.dart';

/// Gestão de usuários (somente administrador).
/// - Busca por nome/e-mail e filtros por perfil e status
/// - Cadastros pendentes (professores) com Aprovar / Recusar
/// - Novo usuário, editar, desativar (com confirmação) e reativar
class UsuariosScreen extends StatefulWidget {
  /// Status já selecionado ao abrir (ex.: 'pendente' pelo atalho do dashboard)
  final String? statusInicial;

  const UsuariosScreen({super.key, this.statusInicial});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  final _service = UsuarioService();
  final _buscaController = TextEditingController();

  List<Usuario> _usuarios = [];
  int _qtdPendentes = 0;
  bool _carregando = true;
  String? _erro;
  String? _perfilFiltro;
  String? _statusFiltro;

  // Evita duplo clique enquanto uma ação está em andamento
  final Set<int> _processando = {};

  @override
  void initState() {
    super.initState();
    _statusFiltro = widget.statusInicial;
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
        _service.listar(perfil: _perfilFiltro, status: _statusFiltro, busca: _buscaController.text),
        // Contagem de pendentes para o aviso no topo, independente dos filtros
        _service.listar(status: 'pendente'),
      ]);
      if (!mounted) return;
      setState(() {
        _usuarios = resultados[0];
        _qtdPendentes = resultados[1].length;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = _msg(e);
        _carregando = false;
      });
    }
  }

  static String _msg(Object e) => mensagemDeErro(e);

  void _avisar(String texto, {bool erro = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: erro ? Colors.red.shade700 : AppColors.greenDark,
      ),
    );
  }

  /// Executa uma ação sobre um usuário, mostra o resultado e recarrega a lista.
  Future<void> _executar(Usuario u, Future<void> Function() acao, String sucesso) async {
    setState(() => _processando.add(u.id));
    try {
      await acao();
      if (!mounted) return;
      _avisar(sucesso);
      await _carregar();
    } catch (e) {
      if (mounted) _avisar(_msg(e), erro: true);
    } finally {
      if (mounted) setState(() => _processando.remove(u.id));
    }
  }

  Future<bool> _confirmar(String titulo, String mensagem, String botao, {bool perigoso = false}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: perigoso ? ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700) : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(botao),
          ),
        ],
      ),
    );
    return ok == true;
  }

  // ---------------- Ações ----------------

  Future<void> _aprovar(Usuario u) => _executar(
        u,
        () => _service.aprovar(u.id),
        'Cadastro de ${u.nome} aprovado. A conta já pode entrar no sistema.',
      );

  Future<void> _recusar(Usuario u) async {
    final ok = await _confirmar(
      'Recusar cadastro',
      'O cadastro de ${u.nome} (${u.email}) será apagado. Esta ação não pode ser desfeita.',
      'Recusar e apagar',
      perigoso: true,
    );
    if (ok) await _executar(u, () => _service.recusar(u.id), 'Cadastro de ${u.nome} recusado.');
  }

  Future<void> _desativar(Usuario u) async {
    final ok = await _confirmar(
      'Desativar usuário',
      '${u.nome} não conseguirá mais entrar no sistema. As publicações dele continuam '
          'preservadas e você pode reativar a conta depois.',
      'Desativar',
      perigoso: true,
    );
    if (ok) await _executar(u, () => _service.desativar(u.id), '${u.nome} foi desativado.');
  }

  Future<void> _reativar(Usuario u) =>
      _executar(u, () => _service.reativar(u.id), '${u.nome} foi reativado.');

  Future<void> _abrirFormulario({Usuario? usuario}) async {
    final salvo = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormularioUsuario(service: _service, usuario: usuario),
    );
    if (salvo == true && mounted) {
      _avisar(usuario == null ? 'Usuário criado.' : 'Alterações salvas.');
      _carregar();
    }
  }

  // ---------------- Interface ----------------

  @override
  Widget build(BuildContext context) {
    final meuEmail = context.watch<AuthProvider>().email;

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
                      'Usuários',
                      style: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _abrirFormulario(),
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: const Text('Novo usuário'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_qtdPendentes > 0 && _statusFiltro != 'pendente') ...[
                _AvisoPendentes(
                  quantidade: _qtdPendentes,
                  onVer: () {
                    setState(() => _statusFiltro = 'pendente');
                    _carregar();
                  },
                ),
                const SizedBox(height: 12),
              ],
              _barraFiltros(),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(child: _conteudo(meuEmail)),
      ],
    );
  }

  Widget _barraFiltros() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 320,
          child: TextField(
            controller: _buscaController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _carregar(),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Buscar por nome ou e-mail',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: IconButton(
                icon: const Icon(Icons.close, size: 18),
                tooltip: 'Limpar busca',
                onPressed: () {
                  _buscaController.clear();
                  _carregar();
                },
              ),
            ),
          ),
        ),
        _Filtro(
          rotulo: 'Perfil',
          valor: _perfilFiltro,
          opcoes: const {
            'administrador': 'Administrador',
            'professor': 'Professor',
            'estudante': 'Estudante',
          },
          onChanged: (v) {
            setState(() => _perfilFiltro = v);
            _carregar();
          },
        ),
        _Filtro(
          rotulo: 'Status',
          valor: _statusFiltro,
          opcoes: const {
            'ativo': 'Ativo',
            'pendente': 'Pendente',
            'inativo': 'Inativo',
          },
          onChanged: (v) {
            setState(() => _statusFiltro = v);
            _carregar();
          },
        ),
      ],
    );
  }

  Widget _conteudo(String? meuEmail) {
    if (_carregando && _usuarios.isEmpty) {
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
    if (_usuarios.isEmpty) {
      return const Center(
        child: Text('Nenhum usuário encontrado com esses filtros.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: _usuarios.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final u = _usuarios[i];
          return _LinhaUsuario(
            usuario: u,
            souEu: u.email == meuEmail,
            processando: _processando.contains(u.id),
            onAprovar: () => _aprovar(u),
            onRecusar: () => _recusar(u),
            onEditar: () => _abrirFormulario(usuario: u),
            onDesativar: () => _desativar(u),
            onReativar: () => _reativar(u),
          );
        },
      ),
    );
  }
}

// =====================================================================
// Componentes
// =====================================================================

class _AvisoPendentes extends StatelessWidget {
  final int quantidade;
  final VoidCallback onVer;

  const _AvisoPendentes({required this.quantidade, required this.onVer});

  @override
  Widget build(BuildContext context) {
    final texto = quantidade == 1
        ? '1 cadastro aguardando aprovação'
        : '$quantidade cadastros aguardando aprovação';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.submetido.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.submetido.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.how_to_reg_outlined, color: AppColors.submetido, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: const TextStyle(fontWeight: FontWeight.w600))),
          TextButton(onPressed: onVer, child: const Text('Ver pendentes')),
        ],
      ),
    );
  }
}

/// Dropdown de filtro com a opção "Todos".
class _Filtro extends StatelessWidget {
  final String rotulo;
  final String? valor;
  final Map<String, String> opcoes;
  final ValueChanged<String?> onChanged;

  const _Filtro({required this.rotulo, required this.valor, required this.opcoes, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      child: DropdownButtonFormField<String?>(
        value: valor,
        isDense: true,
        // Ocupa a caixa e corta com "…" o que não couber (RNF-02)
        isExpanded: true,
        decoration: InputDecoration(
          labelText: rotulo,
          isDense: true,
        ),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
          for (final e in opcoes.entries)
            DropdownMenuItem<String?>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _LinhaUsuario extends StatelessWidget {
  final Usuario usuario;
  final bool souEu;
  final bool processando;
  final VoidCallback onAprovar;
  final VoidCallback onRecusar;
  final VoidCallback onEditar;
  final VoidCallback onDesativar;
  final VoidCallback onReativar;

  const _LinhaUsuario({
    required this.usuario,
    required this.souEu,
    required this.processando,
    required this.onAprovar,
    required this.onRecusar,
    required this.onEditar,
    required this.onDesativar,
    required this.onReativar,
  });

  @override
  Widget build(BuildContext context) {
    final u = usuario;

    final identificacao = Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: u.inativo ? AppColors.border : AppColors.greenLight,
          child: Text(
            u.nome.isNotEmpty ? u.nome[0].toUpperCase() : '?',
            style: TextStyle(
              color: u.inativo ? AppColors.textSecondary : AppColors.greenDark,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                souEu ? '${u.nome} (você)' : u.nome,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: u.inativo ? AppColors.textSecondary : AppColors.textPrimary,
                ),
              ),
              Text(
                u.email,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );

    final etiquetas = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _Etiqueta(Usuario.rotuloPerfil(u.perfil), const Color(0xFF1E56A0)),
        _Etiqueta(Usuario.rotuloStatus(u.status), _corStatus(u.status)),
      ],
    );

    final acoes = processando
        ? const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.greenPrimary),
          )
        : Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (u.pendente) ...[
                OutlinedButton(
                  onPressed: onRecusar,
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                  child: const Text('Recusar'),
                ),
                ElevatedButton(onPressed: onAprovar, child: const Text('Aprovar')),
              ] else ...[
                IconButton(
                  tooltip: 'Editar',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: onEditar,
                ),
                // O admin não pode desativar a própria conta (o backend também bloqueia)
                if (u.ativo && !souEu)
                  IconButton(
                    tooltip: 'Desativar',
                    icon: Icon(Icons.block, size: 20, color: Colors.red.shade700),
                    onPressed: onDesativar,
                  ),
                if (u.inativo)
                  IconButton(
                    tooltip: 'Reativar',
                    icon: const Icon(Icons.restart_alt, size: 20, color: AppColors.greenDark),
                    onPressed: onReativar,
                  ),
              ],
            ],
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: u.pendente ? AppColors.submetido.withValues(alpha: 0.5) : AppColors.border),
      ),
      // Linha completa só quando há espaço disponível para ela (P17); senão, empilhada
      child: LayoutBuilder(builder: (context, espaco) => espaco.maxWidth >= AppLayout.larguraLinhaCompleta
          ? Row(
              children: [
                Expanded(flex: 5, child: identificacao),
                Expanded(flex: 3, child: etiquetas),
                acoes,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                identificacao,
                const SizedBox(height: 10),
                // Empilhado (pouco espaço): etiquetas e ações em linhas próprias, se preciso (RNF-02)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [etiquetas, acoes],
                ),
              ],
            )),
    );
  }

  static Color _corStatus(String status) {
    switch (status) {
      case 'ativo':
        return AppColors.aprovado;
      case 'pendente':
        return AppColors.submetido;
      default:
        return AppColors.rascunho;
    }
  }
}

class _Etiqueta extends StatelessWidget {
  final String texto;
  final Color cor;

  const _Etiqueta(this.texto, this.cor);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(texto, style: TextStyle(fontSize: AppFonte.legenda, fontWeight: FontWeight.bold, color: cor)),
    );
  }
}

/// Diálogo de criar/editar usuário.
class _FormularioUsuario extends StatefulWidget {
  final UsuarioService service;
  final Usuario? usuario; // nulo = novo usuário

  const _FormularioUsuario({required this.service, this.usuario});

  @override
  State<_FormularioUsuario> createState() => _FormularioUsuarioState();
}

class _FormularioUsuarioState extends State<_FormularioUsuario> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _email;
  final _senha = TextEditingController();
  late String _perfil;
  bool _salvando = false;
  String? _erro;

  bool get _novo => widget.usuario == null;

  @override
  void initState() {
    super.initState();
    _nome = TextEditingController(text: widget.usuario?.nome ?? '');
    _email = TextEditingController(text: widget.usuario?.email ?? '');
    _perfil = widget.usuario?.perfil ?? 'professor';
  }

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      if (_novo) {
        await widget.service.criar(
          nome: _nome.text.trim(),
          email: _email.text.trim(),
          senha: _senha.text,
          perfil: _perfil,
        );
      } else {
        final u = widget.usuario!;
        await widget.service.atualizar(
          u.id,
          nome: _nome.text.trim() != u.nome ? _nome.text.trim() : null,
          email: _email.text.trim() != u.email ? _email.text.trim() : null,
          perfil: _perfil != u.perfil ? _perfil : null,
          senha: _senha.text,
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
      title: Text(_novo ? 'Novo usuário' : 'Editar usuário'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nome,
                  decoration: const InputDecoration(labelText: 'Nome *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'E-mail *'),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return 'Informe o e-mail';
                    if (!t.contains('@') || !t.contains('.')) return 'E-mail inválido';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _perfil,
                  decoration: const InputDecoration(labelText: 'Perfil'),
                  items: const [
                    DropdownMenuItem(value: 'estudante', child: Text('Estudante')),
                    DropdownMenuItem(value: 'professor', child: Text('Professor')),
                    DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                  ],
                  onChanged: (v) => setState(() => _perfil = v ?? _perfil),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _senha,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: _novo ? 'Senha inicial *' : 'Nova senha',
                    helperText: _novo ? 'Mínimo de 6 caracteres' : 'Deixe em branco para manter a senha atual',
                  ),
                  validator: (v) {
                    final t = v ?? '';
                    if (_novo && t.isEmpty) return 'Informe uma senha inicial';
                    if (t.isNotEmpty && t.length < 6) return 'Mínimo de 6 caracteres';
                    return null;
                  },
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
