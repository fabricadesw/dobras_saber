import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../publicacoes/publicacoes_list_screen.dart';
import 'dashboard_screen.dart';
import 'usuarios_screen.dart';
import 'projetos_screen.dart';
import '../../core/app_fonte.dart';
import '../../core/app_layout.dart';

/// Item do menu lateral do painel.
class _ItemMenu {
  final String rotulo;
  final IconData icone;

  /// Conteúdo exibido à direita do menu.
  final WidgetBuilder tela;

  const _ItemMenu({required this.rotulo, required this.icone, required this.tela});
}

/// Área logada do sistema. O menu muda conforme o perfil do usuário:
/// - Administrador: Dashboard, Usuários, Projetos, Publicações
///   (R13: os tipos de projeto — Ensino, Pesquisa, Extensão, Indissociável — são fixos; não há tela de categorias)
/// - Professor: Dashboard, Fila de revisão, Publicações, Projetos
/// - Estudante: Minhas publicações
/// Em todos os perfis, nova publicação se cria pelo botão "+ Nova publicação" da lista de
/// publicações (R9e: o item repetido no menu do estudante foi retirado — H4, consistência).
class PainelScreen extends StatefulWidget {
  const PainelScreen({super.key});

  @override
  State<PainelScreen> createState() => _PainelScreenState();
}

class _PainelScreenState extends State<PainelScreen> {
  int _selecionado = 0;

  // Muda a cada retorno do formulário para forçar a lista a recarregar
  int _versaoLista = 0;

  // Filtro de status aplicado ao abrir "Publicações" pelo atalho do dashboard
  String? _filtroPublicacoes;

  // Filtro de status aplicado ao abrir "Usuários" pelo atalho do dashboard
  String? _filtroUsuarios;

  /// Atalho "Cadastros pendentes" do dashboard (admin).
  void _abrirUsuariosPendentes(List<_ItemMenu> itens) {
    final indice = itens.indexWhere((i) => i.rotulo == 'Usuários');
    if (indice < 0) return;
    setState(() {
      _filtroUsuarios = 'pendente';
      _selecionado = indice;
    });
  }

  /// Atalho "Fila de revisão" do dashboard:
  /// professor vai para o item "Fila de revisão"; admin vai para "Publicações"
  /// já filtrada por 'submetido' (admin consulta, mas não avalia — RN-07).
  void _abrirFila(AuthProvider auth, List<_ItemMenu> itens) {
    final alvo = auth.isProfessor ? 'Fila de revisão' : 'Publicações';
    final indice = itens.indexWhere((i) => i.rotulo == alvo);
    if (indice < 0) return;
    setState(() {
      _filtroPublicacoes = auth.isProfessor ? null : 'submetido';
      _versaoLista++;
      _selecionado = indice;
    });
  }

  List<_ItemMenu> _itensDoPerfil(AuthProvider auth) {
    final publicacoes = _ItemMenu(
      rotulo: auth.isGestor ? 'Publicações' : 'Minhas publicações',
      icone: Icons.article_outlined,
      tela: (_) => PublicacoesListScreen(
        key: ValueKey('lista-$_versaoLista-$_filtroPublicacoes'),
        mostrarAppBar: false,
        statusInicial: _filtroPublicacoes,
      ),
    );

    late final List<_ItemMenu> itens;
    final dashboard = _ItemMenu(
      rotulo: 'Dashboard',
      icone: Icons.dashboard_outlined,
      tela: (_) => DashboardScreen(
        onAbrirFila: () => _abrirFila(auth, itens),
        onAbrirUsuariosPendentes: auth.isAdmin ? () => _abrirUsuariosPendentes(itens) : null,
      ),
    );

    if (auth.isAdmin) {
      return itens = [
        dashboard,
        _ItemMenu(
          rotulo: 'Usuários',
          icone: Icons.people_outline,
          tela: (_) => UsuariosScreen(
            key: ValueKey('usuarios-$_filtroUsuarios'),
            statusInicial: _filtroUsuarios,
          ),
        ),
        _ItemMenu(
          rotulo: 'Projetos',
          icone: Icons.folder_outlined,
          tela: (_) => ProjetosScreen(podeExcluir: auth.isAdmin),
        ),
        publicacoes,
      ];
    }

    if (auth.isProfessor) {
      return itens = [
        dashboard,
        _ItemMenu(
          rotulo: 'Fila de revisão',
          icone: Icons.fact_check_outlined,
          // GET /publicacoes/pendentes: só as submetidas dos projetos da equipe do professor
          // (e as de projetos ainda sem coordenador). Ao abrir, o professor aprova ou devolve.
          tela: (_) => PublicacoesListScreen(
            key: ValueKey('fila-$_versaoLista'),
            mostrarAppBar: false,
            filaRevisao: true,
          ),
        ),
        publicacoes,
        _ItemMenu(
          rotulo: 'Projetos',
          icone: Icons.folder_outlined,
          tela: (_) => ProjetosScreen(podeExcluir: auth.isAdmin),
        ),
      ];
    }

    // Estudante (a nova publicação é criada pelo botão da própria lista)
    return [publicacoes];
  }

  Future<void> _tocarItem(BuildContext ctx, List<_ItemMenu> itens, int indice, {bool fecharGaveta = false}) async {
    if (fecharGaveta) Navigator.of(ctx).pop();
    setState(() {
      _selecionado = indice;
      _filtroPublicacoes = null;
      _filtroUsuarios = null;
    });
  }

  Future<void> _sair() async {
    await context.read<AuthProvider>().logout();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final itens = _itensDoPerfil(auth);
    if (_selecionado >= itens.length) {
      _selecionado = 0;
    }
    final itemAtual = itens[_selecionado];
    // Larguras padrão do app (P17): menu lateral só no computador; gaveta no tablet e no celular
    final isDesktop = AppLayout.ehComputador(context);

    final conteudo = Container(
      color: AppColors.background,
      child: itemAtual.tela(context),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.greenDark,
        foregroundColor: Colors.white,
        // No celular o botão de menu abre a gaveta; no desktop mostra "voltar ao catálogo"
        automaticallyImplyLeading: !isDesktop,
        leading: isDesktop
            ? IconButton(
                tooltip: 'Voltar ao catálogo',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        // Título centralizado, como nas demais telas (heurística H4)
        centerTitle: true,
        title: Text(
          isDesktop ? 'Painel · ${itemAtual.rotulo}' : itemAtual.rotulo,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: AppFonte.tituloSecao, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (isDesktop)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _IdentificacaoUsuario(email: auth.email, perfil: auth.perfil),
            ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: _sair,
          ),
        ],
      ),
      drawer: isDesktop
          ? null
          : Drawer(
              child: Builder(
                builder: (ctx) => _MenuLateral(
                  itens: itens,
                  selecionado: _selecionado,
                  email: auth.email,
                  perfil: auth.perfil,
                  onSelecionar: (i) => _tocarItem(ctx, itens, i, fecharGaveta: true),
                  onVoltarCatalogo: () {
                    Navigator.of(ctx).pop(); // fecha a gaveta
                    Navigator.of(context).pop(); // volta para a home
                  },
                ),
              ),
            ),
      body: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 240,
                  child: _MenuLateral(
                    itens: itens,
                    selecionado: _selecionado,
                    onSelecionar: (i) => _tocarItem(context, itens, i),
                  ),
                ),
                const VerticalDivider(width: 1, color: AppColors.border),
                Expanded(child: conteudo),
              ],
            )
          : conteudo,
    );
  }
}

/// Lista de opções do menu (usada na barra lateral e na gaveta).
class _MenuLateral extends StatelessWidget {
  final List<_ItemMenu> itens;
  final int selecionado;
  final ValueChanged<int> onSelecionar;
  final VoidCallback? onVoltarCatalogo;
  final String? email;
  final String? perfil;

  const _MenuLateral({
    required this.itens,
    required this.selecionado,
    required this.onSelecionar,
    this.onVoltarCatalogo,
    this.email,
    this.perfil,
  });

  @override
  Widget build(BuildContext context) {
    // Material (e não Container com cor): o ListTile desenha o efeito de toque no Material
    return Material(
      color: AppColors.cardBg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Na gaveta (celular) mostra quem está logado no topo
            if (email != null)
              Container(
                color: AppColors.greenDark,
                padding: const EdgeInsets.all(16),
                child: _IdentificacaoUsuario(email: email, perfil: perfil),
              ),
            const SizedBox(height: 12),
            for (var i = 0; i < itens.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: _BotaoMenu(
                  item: itens[i],
                  selecionado: i == selecionado,
                  onTap: () => onSelecionar(i),
                ),
              ),
            const Spacer(),
            if (onVoltarCatalogo != null) ...[
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                leading: const Icon(Icons.storefront_outlined, color: AppColors.textSecondary),
                title: const Text('Voltar ao catálogo', style: TextStyle(fontSize: AppFonte.corpo)),
                onTap: onVoltarCatalogo,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BotaoMenu extends StatelessWidget {
  final _ItemMenu item;
  final bool selecionado;
  final VoidCallback onTap;

  const _BotaoMenu({required this.item, required this.selecionado, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cor = selecionado ? AppColors.greenDark : AppColors.textPrimary;
    return Material(
      color: selecionado ? AppColors.greenLight : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(item.icone, size: 20, color: cor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.rotulo,
                  style: TextStyle(
                    fontSize: AppFonte.corpo,
                    color: cor,
                    fontWeight: selecionado ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IdentificacaoUsuario extends StatelessWidget {
  final String? email;
  final String? perfil;

  const _IdentificacaoUsuario({this.email, this.perfil});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: Colors.white.withValues(alpha: 0.2),
          child: const Icon(Icons.person_outline, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                email ?? 'Usuário',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: AppFonte.legenda, fontWeight: FontWeight.bold),
              ),
              Text(
                (perfil ?? '').toUpperCase(),
                style: const TextStyle(color: Color(0xFFD0E7D2), fontSize: AppFonte.legenda),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
