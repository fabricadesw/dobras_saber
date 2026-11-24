import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../models/area_conhecimento.dart';
import '../models/categoria.dart';
import '../models/publicacao.dart';
import '../providers/auth_provider.dart';
import '../providers/publicacao_provider.dart';
import '../services/categoria_service.dart';
import '../services/publicacao_service.dart' show EscopoPublicacoes;
import 'login_screen.dart';
import 'painel/painel_screen.dart';
import 'publicacoes/publicacao_detail_screen.dart';
import '../core/app_fonte.dart';
import '../core/app_layout.dart';
import '../core/texto.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _buscaController = TextEditingController();
  String _categoriaSelecionada = 'Todas';

  // Filtro por área do conhecimento (CNPq), em cascata:
  // grande área -> área -> subárea. Especialidade fica de fora da barra lateral
  // (são 872), mas continua encontrável pela busca.
  String? _grandeAreaSel;
  String? _areaSel;
  String? _subareaSel;

  // Filtro por projeto (RF-VIS-02). Também é ativado pelo detalhe da publicação,
  // ao clicar no nome do projeto.
  int? _projetoSel;

  // Tipo de produto (RN-14, RF-VIS-02): código selecionado no filtro
  String? _tipoProdutoSel;
  final TextEditingController _buscaProjetoController = TextEditingController();
  static const _maxProjetosVisiveis = 8;

  // Categorias dos filtros, cadastradas pelo administrador (GET /categorias/)
  final _categoriaService = CategoriaService();
  List<Categoria> _categorias = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PublicacaoProvider>(context, listen: false).carregarPublicacoes(escopo: EscopoPublicacoes.publico);
    });
    _carregarCategorias();
  }

  Future<void> _carregarCategorias() async {
    try {
      final lista = await _categoriaService.listarCategorias();
      if (!mounted) return;
      setState(() {
        _categorias = lista;
        // Se a categoria selecionada foi excluída/renomeada, volta para "Todas"
        if (_categoriaSelecionada != 'Todas' &&
            !lista.any((c) => c.nome.toLowerCase() == _categoriaSelecionada.toLowerCase())) {
          _categoriaSelecionada = 'Todas';
        }
      });
    } catch (_) {
      // Sem categorias o catálogo continua funcionando, só sem esse filtro
    }
  }

  /// Quantas publicações (já carregadas no catálogo) pertencem à categoria.
  int _contarNaCategoria(List<dynamic> publicacoes, String nome) {
    final alvo = nome.toLowerCase();
    return publicacoes
        .where((p) => (_toMap(p)['categoria'] ?? '').toString().toLowerCase() == alvo)
        .length;
  }

  // Painel de filtros do celular/tablet (P01): é outra rota, então precisa ser avisado
  // quando um filtro muda para se redesenhar. Todo setState desta tela incrementa este contador.
  final _versaoFiltros = ValueNotifier<int>(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _versaoFiltros.value++;
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaProjetoController.dispose();
    _versaoFiltros.dispose();
    super.dispose();
  }

  /// Quantos filtros estão ligados (a busca não conta: ela fica sempre visível no cabeçalho).
  int get _qtdFiltrosAtivos => [
        _categoriaSelecionada != 'Todas',
        _tipoProdutoSel != null,
        _grandeAreaSel != null,
        _projetoSel != null,
      ].where((ligado) => ligado).length;

  /// Há algo restringindo o catálogo (filtro ou busca)?
  bool get _temRestricao => _qtdFiltrosAtivos > 0 || _buscaController.text.trim().isNotEmpty;

  /// R9c: desliga todos os filtros e apaga a busca — volta ao catálogo completo (H3).
  void _limparTudo() {
    _buscaController.clear();
    _limparFiltros();
  }

  void _limparFiltros() {
    setState(() {
      _categoriaSelecionada = 'Todas';
      _tipoProdutoSel = null;
      _grandeAreaSel = null;
      _areaSel = null;
      _subareaSel = null;
      _projetoSel = null;
      _buscaProjetoController.clear();
    });
  }

  // --- PROJETO ---

  /// Projetos que têm publicações no catálogo, com a contagem, em ordem alfabética.
  List<_OpcaoProjeto> _opcoesProjeto(List<dynamic> publicacoes) {
    final porId = <int, _OpcaoProjeto>{};
    for (final pub in publicacoes) {
      final m = _toMap(pub);
      final id = m['projetoId'];
      if (id is! int) continue;
      final atual = porId[id];
      porId[id] = _OpcaoProjeto(id, (m['projeto'] ?? '').toString(), (atual?.quantidade ?? 0) + 1);
    }
    final lista = porId.values.toList()
      ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return lista;
  }

  void _selecionarProjeto(int? id) {
    setState(() => _projetoSel = (_projetoSel == id) ? null : id);
  }

  /// Aplica busca, tipo, área e projeto às publicações carregadas.
  /// R9d: [ignorar] deixa uma seção de fora — cada seção da barra lateral conta as opções
  /// com os OUTROS filtros aplicados (filtro facetado), sem esconder as alternativas dela mesma.
  List<dynamic> _filtrar(List<dynamic> publicacoes, {_Secao? ignorar}) {
    // R9a: a busca ignora maiúsculas e acentos ("historia" encontra "História")
    final termoBusca = semAcento(_buscaController.text.trim());
    return publicacoes.where((pubObj) {
      final pub = _toMap(pubObj);
      final titulo = semAcento((pub['titulo'] ?? '').toString());
      final resumo = semAcento((pub['resumo'] ?? pub['descricao'] ?? '').toString());
      final autor = semAcento((pub['autor'] ?? '').toString());
      final projeto = semAcento((pub['projeto'] ?? '').toString());
      final textoCompleto = semAcento((pub['textoBusca'] ?? '').toString()); // conteúdo + instruções de uso

      // A busca também encontra pelo nome da área (inclusive a especialidade) e do projeto
      final areas = semAcento(_caminho(pubObj).map((a) => a.nome).join(' '));
      final bateBusca = termoBusca.isEmpty ||
          titulo.contains(termoBusca) ||
          resumo.contains(termoBusca) ||
          textoCompleto.contains(termoBusca) ||
          autor.contains(termoBusca) ||
          areas.contains(termoBusca) ||
          projeto.contains(termoBusca) ||
          semAcento((pub['tipoProdutoNome'] ?? '').toString()).contains(termoBusca);

      final bateCategoria = ignorar == _Secao.tipoProjeto ||
          _categoriaSelecionada == 'Todas' ||
          (pub['categoria'] ?? '').toString().toLowerCase() == _categoriaSelecionada.toLowerCase();

      final bateProjeto = ignorar == _Secao.projeto || _projetoSel == null || pub['projetoId'] == _projetoSel;
      final bateTipoProduto =
          ignorar == _Secao.tipoProduto || _tipoProdutoSel == null || pub['tipoProduto'] == _tipoProdutoSel;
      final bateArea = ignorar == _Secao.area || _bateArea(pubObj);

      return bateBusca && bateCategoria && bateProjeto && bateTipoProduto && bateArea;
    }).toList();
  }

  // --- ÁREA DO CONHECIMENTO ---

  List<AreaConhecimento> _caminho(dynamic pub) =>
      (_toMap(pub)['areaCaminho'] as List<AreaConhecimento>?) ?? const [];

  /// A publicação está dentro da seleção atual de grande área / área / subárea?
  bool _bateArea(dynamic pub) {
    final selecao = [_grandeAreaSel, _areaSel, _subareaSel];
    final caminho = _caminho(pub);
    for (var i = 0; i < selecao.length; i++) {
      final escolhido = selecao[i];
      if (escolhido == null) break;
      if (caminho.length <= i || caminho[i].codigo != escolhido) return false;
    }
    return true;
  }

  /// Itens de um nível (0 = grande área, 1 = área, 2 = subárea) que têm publicações,
  /// dentro do item escolhido no nível acima, com a contagem de cada um.
  List<MapEntry<AreaConhecimento, int>> _opcoesNivel(List<dynamic> publicacoes, int nivel,
      {List<dynamic>? todasAsAreas}) {
    final pai = nivel == 0 ? null : (nivel == 1 ? _grandeAreaSel : _areaSel);
    final contagem = <String, int>{};
    final itens = <String, AreaConhecimento>{};
    for (final pub in publicacoes) {
      final caminho = _caminho(pub);
      if (caminho.length <= nivel) continue;
      if (pai != null && caminho[nivel - 1].codigo != pai) continue;
      final item = caminho[nivel];
      itens[item.codigo] = item;
      contagem[item.codigo] = (contagem[item.codigo] ?? 0) + 1;
    }
    // R9d: o item escolhido neste nível nunca some (aparece com 0), para poder ser desmarcado
    final escolhido = [_grandeAreaSel, _areaSel, _subareaSel][nivel];
    if (escolhido != null && !itens.containsKey(escolhido) && todasAsAreas != null) {
      for (final pub in todasAsAreas) {
        final caminho = _caminho(pub);
        if (caminho.length > nivel && caminho[nivel].codigo == escolhido) {
          itens[escolhido] = caminho[nivel];
          contagem[escolhido] = 0;
          break;
        }
      }
    }
    final lista = itens.values.map((a) => MapEntry(a, contagem[a.codigo]!)).toList()
      ..sort((a, b) => a.key.nome.compareTo(b.key.nome));
    return lista;
  }

  void _selecionarArea(int nivel, String codigo) {
    setState(() {
      final atual = [_grandeAreaSel, _areaSel, _subareaSel][nivel];
      // Clicar de novo no item escolhido desfaz a escolha (e os níveis abaixo)
      final novo = atual == codigo ? null : codigo;
      if (nivel == 0) {
        _grandeAreaSel = novo;
        _areaSel = null;
        _subareaSel = null;
      } else if (nivel == 1) {
        _areaSel = novo;
        _subareaSel = null;
      } else {
        _subareaSel = novo;
      }
    });
  }

  // --- CONVERSOR AUXILIAR DE MODELO/MAPA PARA MAPA DE EXIBIÇÃO ---
  Map<String, dynamic> _toMap(dynamic item) {
    if (item == null) return {};

    // 1. Tratamento direto para instâncias da classe Publicacao
    if (item is Publicacao) {
      return {
        'id': item.id,
        'titulo': item.titulo,
        'resumo': item.resumo ?? (item.conteudo.length > 120 ? '${item.conteudo.substring(0, 120)}...' : item.conteudo),
        'autor': item.autor?.nome ?? 'Autor institucional',
        'modalidade': item.status,
        'categoria': item.categoria?.nome ?? 'Geral',
        'projeto': item.projeto?.nome ?? 'Dobras do Saber',
        'projetoId': item.projeto?.id,
        'tipoProduto': item.tipoProduto,
        'tipoProdutoNome': item.tipoProdutoNome,
        // Texto completo só para a busca (R9a): o campo promete "título, resumo ou conteúdo"
        'textoBusca': '${item.conteudo} ${item.instrucoesUso ?? ''}',
        'ano': item.dataCriacao.year.toString(),
        'areaCaminho': item.projeto?.areaCaminho ?? const <AreaConhecimento>[],
      };
    }

    // 2. Tratamento para Map vindo da API
    if (item is Map<String, dynamic>) {
      return {
        'id': item['id'],
        'titulo': item['titulo'] ?? 'Sem título',
        'resumo': item['resumo'] ?? item['conteudo'] ?? 'Sem resumo disponível.',
        'autor': item['autor']?['nome'] ?? item['autor_nome'] ?? 'Autor institucional',
        'modalidade': item['status'] ?? item['modalidade'] ?? 'Ensino',
        'categoria': item['categoria']?['nome'] ?? item['categoria_nome'] ?? 'Geral',
        'projeto': item['projeto']?['nome'] ?? item['projeto_nome'] ?? 'Dobras do Saber',
        'projetoId': ((item['projeto']?['id'] ?? item['projeto_id']) as num?)?.toInt(),
        'tipoProduto': item['tipo_produto']?.toString(),
        'tipoProdutoNome': item['tipo_produto_nome']?.toString(),
        'textoBusca': '${item['conteudo'] ?? ''} ${item['instrucoes_uso'] ?? ''}',
        'ano': item['data_criacao'] != null
            ? item['data_criacao'].toString().split('-').first
            : '2026',
        'areaCaminho': ((item['projeto']?['area_caminho'] as List<dynamic>?) ?? [])
            .map((a) => AreaConhecimento.fromJson(a as Map<String, dynamic>))
            .toList(),
      };
    }

    return {
      'titulo': 'Sem título',
      'resumo': 'Sem resumo disponível.',
      'autor': 'Autor institucional',
      'modalidade': 'Ensino',
      'categoria': 'Geral',
      'projeto': 'Dobras do Saber',
      'ano': '2026',
    };
  }

  /// Recarrega o catálogo público (o provider é compartilhado com o painel,
  /// que usa outras listagens, então sempre recarregamos ao voltar para cá).
  void _recarregarCatalogo() {
    Provider.of<PublicacaoProvider>(context, listen: false)
        .carregarPublicacoes(escopo: EscopoPublicacoes.publico);
  }

  Future<void> _abrirPainel() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PainelScreen()),
    );
    if (mounted) {
      _recarregarCatalogo();
      _carregarCategorias();
    }
  }

  Future<void> _abrirDetalhe(int id) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicacaoDetailScreen(
          publicacaoId: id,
          // Clicar no nome do projeto no detalhe volta ao catálogo filtrado por ele
          onVerProjeto: (projetoId) {
            if (mounted) setState(() => _projetoSel = projetoId);
          },
        ),
      ),
    );
    if (mounted) _recarregarCatalogo();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final publicacaoProvider = Provider.of<PublicacaoProvider>(context);

    // Larguras padrão do app (P17): no computador a barra lateral de filtros fica visível;
    // no tablet e no celular os filtros abrem num painel (P01)
    final tela = AppLayout.tipo(context);
    final isDesktop = tela == TipoTela.computador;
    final margem = AppLayout.margem(context);

    final todas = publicacaoProvider.publicacoes;
    final listaFiltrada = _filtrar(todas);
    // Nome do projeto filtrado (para o aviso acima da grade, visível também no celular)
    String? nomeProjetoSel;
    if (_projetoSel != null) {
      for (final p in _opcoesProjeto(todas)) {
        if (p.id == _projetoSel) nomeProjetoSel = p.nome;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ==================== CABEÇALHO ====================
          _cabecalho(authProvider, tela),

          // ==================== CORPO DA PÁGINA ====================
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(margem),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sidebar de Filtros
                  if (isDesktop) ...[
                    SizedBox(
                      width: 260,
                      child: _buildSidebarFiltros(publicacaoProvider.publicacoes),
                    ),
                    const SizedBox(width: 24),
                  ],

                  // Grid de Produtos
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(
                              child: Text(
                                'Produtos acadêmicos',
                                style: TextStyle(
                                  fontSize: AppFonte.tituloPagina,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Contador e "Ver todos" juntos, à direita (o spaceBetween os separava)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  listaFiltrada.length == todas.length
                                      ? '${todas.length} produtos'
                                      : '${listaFiltrada.length} de ${todas.length} produtos',
                                  style: const TextStyle(
                                    fontSize: AppFonte.secundario,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                // R9c: atalho para voltar ao catálogo completo (no celular, o "Limpar tudo"
                                // da faixa logo abaixo já cumpre o papel e falta espaço nesta linha)
                                if (_temRestricao && !AppLayout.ehCelular(context))
                                  TextButton(
                                    onPressed: _limparTudo,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      minimumSize: const Size(0, 36),
                                    ),
                                    child: const Text('Ver todos'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        // Celular e tablet: botão "Filtros (n)" (P01)
                        if (!isDesktop) ...[
                          const SizedBox(height: 12),
                          _botaoFiltros(todas),
                        ],
                        // R9c: faixa "filtros ativos", em todas as larguras (H1, H3)
                        if (_temRestricao) ...[
                          const SizedBox(height: 10),
                          _faixaFiltrosAtivos(todas, nomeProjetoSel),
                        ],
                        const SizedBox(height: 16),

                        if (publicacaoProvider.carregando)
                          const Padding(
                            padding: EdgeInsets.all(48.0),
                            child: Center(
                              child: CircularProgressIndicator(color: AppColors.greenPrimary),
                            ),
                          )
                        else if (publicacaoProvider.erro != null && publicacaoProvider.publicacoes.isEmpty)
                          // Falha ao carregar (ex.: servidor fora do ar): não dizer "nenhum produto" (H9)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(40),
                            decoration: BoxDecoration(
                              color: AppColors.cardBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.cloud_off_outlined, size: 48, color: AppColors.textSecondary),
                                const SizedBox(height: 12),
                                Text(
                                  publicacaoProvider.erro!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppColors.textPrimary, fontSize: AppFonte.corpo),
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton.icon(
                                  onPressed: () => Provider.of<PublicacaoProvider>(context, listen: false)
                                      .carregarPublicacoes(escopo: EscopoPublicacoes.publico),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Tentar novamente'),
                                ),
                              ],
                            ),
                          )
                        else if (publicacaoProvider.publicacoes.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(40),
                            decoration: BoxDecoration(
                              color: AppColors.cardBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: const [
                                Icon(Icons.folder_open_outlined, size: 48, color: AppColors.textSecondary),
                                SizedBox(height: 12),
                                Text(
                                  'Nenhum produto acadêmico encontrado.',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: AppFonte.corpo),
                                ),
                              ],
                            ),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              // 1, 2 ou 3 colunas conforme o espaço disponível (P17)
                              final crossAxisCount = AppLayout.colunasGrade(constraints.maxWidth);

                              if (listaFiltrada.isEmpty) {
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(40),
                                  decoration: BoxDecoration(
                                    color: AppColors.cardBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.search_off, size: 48, color: AppColors.textSecondary),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'Nenhum produto corresponde aos filtros selecionados.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: AppColors.textSecondary, fontSize: AppFonte.corpo),
                                      ),
                                      const SizedBox(height: 16),
                                      // R9c: saída clara quando nada é encontrado (H3, H9)
                                      OutlinedButton.icon(
                                        onPressed: _limparTudo,
                                        icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                                        label: const Text('Limpar filtros e ver todos os produtos'),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: listaFiltrada.length,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  // Mais baixo sem o botão "Acessar material" (D6, P12)
                                  // Uma coluna (celular): um pouco mais alto, pois os selos podem ocupar duas linhas
                                  mainAxisExtent: crossAxisCount == 1 ? 236 : 204,
                                ),
                                itemBuilder: (context, index) {
                                  final item = listaFiltrada[index];
                                  return _buildCardPublicacao(item);
                                },
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== WIDGET DA SIDEBAR ====================
  Widget _buildSidebarFiltros(List<dynamic> publicacoes) {
    final totalProdutos = publicacoes.length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Filtros',
                  style: TextStyle(fontSize: AppFonte.corpo, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              // R9c: só aparece com algum filtro ligado
              if (_temRestricao)
                TextButton(
                  onPressed: _limparTudo,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Limpar'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ..._conteudoFiltros(publicacoes),
          const SizedBox(height: 24),
          const Divider(color: AppColors.border),
          const SizedBox(height: 16),
          Text(
            '$totalProdutos',
            style: const TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold, color: AppColors.greenPrimary),
          ),
          const Text('Produtos publicados', style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  /// Seções de filtro (tipo de projeto, tipo de produto, área e projeto). As mesmas na barra
  /// lateral do computador e no painel do celular/tablet, para não haver duas versões.
  List<Widget> _conteudoFiltros(List<dynamic> publicacoes) {
    // R9d: cada seção conta com os outros filtros e a busca já aplicados
    final baseTipoProjeto = _filtrar(publicacoes, ignorar: _Secao.tipoProjeto);
    final baseTipoProduto = _filtrar(publicacoes, ignorar: _Secao.tipoProduto);
    final baseArea = _filtrar(publicacoes, ignorar: _Secao.area);
    final baseProjeto = _filtrar(publicacoes, ignorar: _Secao.projeto);
    final totalProdutos = baseTipoProjeto.length;
    return [
      _buildTituloSecaoFiltro('TIPO DE PROJETO'),
      _buildItemFiltro('Todas', _categoriaSelecionada == 'Todas', () {
        setState(() => _categoriaSelecionada = 'Todas');
      }, contagem: totalProdutos),
      for (final cat in _categorias)
        _buildItemFiltro(cat.nome, _categoriaSelecionada == cat.nome, () {
          setState(() => _categoriaSelecionada = cat.nome);
        }, contagem: _contarNaCategoria(baseTipoProjeto, cat.nome)),
      if (_categorias.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(
            'Nenhuma categoria cadastrada.',
            style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
          ),
        ),

      const SizedBox(height: 20),
      ..._buildFiltroTipoProduto(baseTipoProduto, publicacoes),

      const SizedBox(height: 20),
      _buildTituloSecaoFiltro('ÁREA DO CONHECIMENTO'),
      _buildItemFiltro('Todas', _grandeAreaSel == null, () {
        setState(() {
          _grandeAreaSel = null;
          _areaSel = null;
          _subareaSel = null;
        });
      }, contagem: baseArea.length),
      for (final g in _opcoesNivel(baseArea, 0, todasAsAreas: publicacoes)) ...[
        _buildItemFiltro(g.key.nome, _grandeAreaSel == g.key.codigo,
            () => _selecionarArea(0, g.key.codigo), contagem: g.value),
        if (_grandeAreaSel == g.key.codigo)
          for (final a in _opcoesNivel(baseArea, 1, todasAsAreas: publicacoes)) ...[
            _buildItemFiltro(a.key.nome, _areaSel == a.key.codigo,
                () => _selecionarArea(1, a.key.codigo), contagem: a.value, recuo: 1),
            if (_areaSel == a.key.codigo)
              for (final sa in _opcoesNivel(baseArea, 2, todasAsAreas: publicacoes))
                _buildItemFiltro(sa.key.nome, _subareaSel == sa.key.codigo,
                    () => _selecionarArea(2, sa.key.codigo), contagem: sa.value, recuo: 2),
          ],
      ],
      if (_opcoesNivel(baseArea, 0, todasAsAreas: publicacoes).isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(
            'As publicações ainda não têm projeto classificado.',
            style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
          ),
        ),

      const SizedBox(height: 20),
      ..._buildFiltroProjeto(baseProjeto, publicacoes),
    ];
  }

  // ==================== FILTROS NO CELULAR E NO TABLET (P01) ====================

  /// Nome da área escolhida (o nível mais específico), para o chip de filtro ligado.
  String? _nomeAreaSelecionada(List<dynamic> publicacoes) {
    final codigo = _subareaSel ?? _areaSel ?? _grandeAreaSel;
    if (codigo == null) return null;
    for (final pub in publicacoes) {
      for (final a in _caminho(pub)) {
        if (a.codigo == codigo) return a.nome;
      }
    }
    return null;
  }

  String? _nomeTipoProdutoSelecionado(List<dynamic> publicacoes) {
    if (_tipoProdutoSel == null) return null;
    for (final pub in publicacoes) {
      final m = _toMap(pub);
      if (m['tipoProduto'] == _tipoProdutoSel) return (m['tipoProdutoNome'] ?? _tipoProdutoSel).toString();
    }
    return _tipoProdutoSel;
  }

  Widget _chipFiltro(String texto, String dicaRemover, VoidCallback aoRemover, {IconData? icone}) {
    return InputChip(
      avatar: icone == null ? null : Icon(icone, size: 16, color: AppColors.greenDark),
      label: Text(
        texto,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.greenDark),
      ),
      backgroundColor: AppColors.greenLight,
      side: BorderSide.none,
      deleteIcon: const Icon(Icons.close, size: 16),
      deleteButtonTooltipMessage: dicaRemover,
      onDeleted: aoRemover,
    );
  }

  /// Celular e tablet: botão "Filtros (n)" que abre o painel com os filtros (P01).
  Widget _botaoFiltros(List<dynamic> todas) {
    final qtd = _qtdFiltrosAtivos;
    return OutlinedButton.icon(
      onPressed: () => _abrirFiltros(todas),
      icon: const Icon(Icons.tune, size: 18),
      label: Text(qtd == 0 ? 'Filtros' : 'Filtros ($qtd)'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.greenDark,
        backgroundColor: AppColors.cardBg,
        side: BorderSide(color: qtd == 0 ? AppColors.campoBorda : AppColors.greenDark),
      ),
    );
  }

  /// R9c — Faixa "filtros ativos" acima dos cards, igual em todas as larguras:
  /// cada filtro (e a busca) como etiqueta com ✕, mais "Limpar tudo" (H1: o que está filtrado;
  /// H3: saída fácil para voltar ao catálogo completo).
  Widget _faixaFiltrosAtivos(List<dynamic> todas, String? nomeProjetoSel) {
    final nomeArea = _nomeAreaSelecionada(todas);
    final nomeTipo = _nomeTipoProdutoSelecionado(todas);
    final busca = _buscaController.text.trim();
    return Semantics(
      container: true,
      label: 'Filtros ativos',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (_categoriaSelecionada != 'Todas')
            _chipFiltro(_categoriaSelecionada, 'Remover filtro de tipo de projeto',
                () => setState(() => _categoriaSelecionada = 'Todas')),
          if (nomeTipo != null)
            _chipFiltro(nomeTipo, 'Remover filtro de tipo de produto', () => setState(() => _tipoProdutoSel = null)),
          if (nomeArea != null)
            _chipFiltro(nomeArea, 'Remover filtro de área', () {
              setState(() {
                _grandeAreaSel = null;
                _areaSel = null;
                _subareaSel = null;
              });
            }),
          if (nomeProjetoSel != null)
            _chipFiltro('Projeto: $nomeProjetoSel', 'Remover filtro de projeto',
                () => setState(() => _projetoSel = null),
                icone: Icons.folder_outlined),
          if (busca.isNotEmpty)
            _chipFiltro('Busca: "$busca"', 'Remover a busca', () => setState(_buscaController.clear),
                icone: Icons.search),
          TextButton.icon(
            onPressed: _limparTudo,
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Limpar tudo'),
            style: TextButton.styleFrom(minimumSize: const Size(0, 36)),
          ),
        ],
      ),
    );
  }

  /// Painel que sobe da parte de baixo da tela com os mesmos filtros da barra lateral.
  /// O catálogo atrás já filtra a cada toque; "Ver n produtos" só fecha o painel.
  Future<void> _abrirFiltros(List<dynamic> todas) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.cardBg,
      builder: (contexto) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (contexto, rolagem) => ValueListenableBuilder<int>(
          valueListenable: _versaoFiltros,
          builder: (contexto, versao, filho) {
            final visiveis = _filtrar(todas).length;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            _qtdFiltrosAtivos == 0 ? 'Filtros' : 'Filtros ($_qtdFiltrosAtivos)',
                            style: const TextStyle(
                              fontSize: AppFonte.tituloSecao,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _qtdFiltrosAtivos == 0 ? null : _limparFiltros,
                        child: const Text('Limpar'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Expanded(
                  child: ListView(
                    controller: rolagem,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    children: _conteudoFiltros(todas),
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(contexto),
                        child: Text(visiveis == 1 ? 'Ver 1 produto' : 'Ver $visiveis produtos'),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ==================== CABEÇALHO (P13) ====================

  /// Celular: duas linhas (marca e conta em cima; busca embaixo, na largura toda).
  /// Tablet: uma linha compacta. Computador: como antes.
  Widget _cabecalho(AuthProvider auth, TipoTela tela) {
    final celular = tela == TipoTela.celular;
    final computador = tela == TipoTela.computador;
    final marca = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/logo.png',
          semanticLabel: 'Logotipo Dobras do Saber',
          height: celular ? 32 : 38,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.menu_book_outlined,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                computador ? 'Dobras do Saber (IFRS Osório)' : 'Dobras do Saber',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: AppFonte.corpo,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'Repositório Institucional',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Color(0xFFD0E7D2), fontSize: AppFonte.legenda),
              ),
            ],
          ),
        ),
      ],
    );

    // R9c: clicar no logo ou no nome volta ao catálogo completo (padrão da web)
    final marcaClicavel = Tooltip(
      message: 'Ver todo o catálogo',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _limparTudo,
          borderRadius: BorderRadius.circular(8),
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: marca),
        ),
      ),
    );

    return Container(
      color: AppColors.greenDark,
      padding: EdgeInsets.symmetric(horizontal: celular ? 16 : 24, vertical: celular ? 10 : 14),
      child: SafeArea(
        bottom: false,
        child: celular
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: marcaClicavel),
                      const SizedBox(width: 8),
                      _acoesConta(auth, tela),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _campoBusca(),
                ],
              )
            : Row(
                children: [
                  // Largura máxima para a marca: o nome corta com "…" em vez de empurrar a busca
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: computador ? 320 : 200),
                    child: marcaClicavel,
                  ),
                  SizedBox(width: computador ? 32 : 16),
                  // R9b: a busca fica centralizada no espaço livre; sem o Align, o Expanded
                  // esticava o campo e o limite de 480 px de _campoBusca() não valia
                  Expanded(child: Align(alignment: Alignment.center, child: _campoBusca())),
                  SizedBox(width: computador ? 24 : 12),
                  _acoesConta(auth, tela),
                ],
              ),
      ),
    );
  }

  Widget _campoBusca() {
    return Container(
      height: 40,
      constraints: const BoxConstraints(maxWidth: 480),
      child: TextField(
        controller: _buscaController,
        onChanged: (val) {
          setState(() {});
        },
        style: const TextStyle(color: Colors.white, fontSize: AppFonte.secundario),
        decoration: InputDecoration(
          hintText: 'Buscar por título, resumo ou conteúdo...',
          hintStyle: const TextStyle(color: Color(0xFFE2F0E4), fontSize: AppFonte.secundario), // contraste 4,65:1 (RNF-05)
          prefixIcon: const Icon(Icons.search, color: Color(0xFFB0D8B8), size: 18),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.12),
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF008037)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF008037)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.white, width: 1.5),
          ),
        ),
      ),
    );
  }

  /// "Entrar" para visitantes; para quem entrou: Painel, conta e Sair.
  /// No celular e no tablet o e-mail sai do cabeçalho (falta espaço) e o "Painel" vira só ícone no celular.
  Widget _acoesConta(AuthProvider auth, TipoTela tela) {
    final celular = tela == TipoTela.celular;
    final computador = tela == TipoTela.computador;
    if (!auth.autenticado) {
      return ElevatedButton.icon(
        onPressed: () async {
          // Aguarda o retorno do Login para recarregar as publicações com o token JWT
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
          if (mounted) {
            Provider.of<PublicacaoProvider>(context, listen: false).carregarPublicacoes(escopo: EscopoPublicacoes.publico);
          }
        },
        icon: const Icon(Icons.login, size: 16, color: AppColors.greenDark),
        label: const Text(
          'Entrar',
          style: TextStyle(
            color: AppColors.greenDark,
            fontWeight: FontWeight.bold,
            fontSize: AppFonte.secundario,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: celular ? 12 : 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Acesso à área logada (menu muda conforme o perfil). R11: maleta ("área de trabalho"), e não o ícone
        // de dashboard — o estudante não tem dashboard e o ícone já é do item Dashboard do painel (H4)
        if (celular)
          IconButton(
            onPressed: _abrirPainel,
            tooltip: 'Painel',
            style: IconButton.styleFrom(backgroundColor: Colors.white),
            icon: const Icon(Icons.work_outline, size: 18, color: AppColors.greenDark),
          )
        else
          ElevatedButton.icon(
            onPressed: _abrirPainel,
            icon: const Icon(Icons.work_outline, size: 16, color: AppColors.greenDark),
            label: const Text(
              'Painel',
              style: TextStyle(
                color: AppColors.greenDark,
                fontWeight: FontWeight.bold,
                fontSize: AppFonte.secundario,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        if (computador) ...[
          const SizedBox(width: 16),
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: const Icon(Icons.person_outline, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                auth.email ?? 'Usuário',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: AppFonte.legenda,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                (auth.perfil ?? 'Membro').toUpperCase(),
                style: const TextStyle(color: Color(0xFFD0E7D2), fontSize: AppFonte.legenda),
              ),
            ],
          ),
          const SizedBox(width: 12),
        ] else
          const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.white, size: 20),
          // Fora do computador o e-mail não aparece; a dica do botão diz quem está saindo
          tooltip: computador ? 'Sair' : 'Sair (${auth.email ?? 'usuário'})',
          onPressed: () async {
            await auth.logout();
            if (mounted) {
              Provider.of<PublicacaoProvider>(context, listen: false).carregarPublicacoes(escopo: EscopoPublicacoes.publico);
            }
          },
        ),
      ],
    );
  }

  /// Seção TIPO DE PRODUTO (RN-14): só os tipos que têm publicações, com a contagem.
  /// Publicações antigas sem tipo ("pendente") não entram na lista.
  /// R9d: [publicacoes] já vem filtrada pelas outras seções; [todas] serve para manter o tipo escolhido.
  List<Widget> _buildFiltroTipoProduto(List<dynamic> publicacoes, List<dynamic> todas) {
    final contagem = <String, int>{};
    final nomes = <String, String>{};
    for (final pub in publicacoes) {
      final m = _toMap(pub);
      final codigo = m['tipoProduto'];
      if (codigo is! String || codigo.isEmpty) continue;
      contagem[codigo] = (contagem[codigo] ?? 0) + 1;
      nomes[codigo] = (m['tipoProdutoNome'] ?? codigo).toString();
    }
    // O tipo escolhido nunca some (aparece com 0), para poder ser desmarcado
    final escolhido = _tipoProdutoSel;
    if (escolhido != null && !contagem.containsKey(escolhido)) {
      contagem[escolhido] = 0;
      nomes[escolhido] = _nomeTipoProdutoSelecionado(todas) ?? escolhido;
    }
    final codigos = contagem.keys.toList()
      ..sort((a, b) => nomes[a]!.toLowerCase().compareTo(nomes[b]!.toLowerCase()));
    return [
      _buildTituloSecaoFiltro('TIPO DE PRODUTO'),
      _buildItemFiltro('Todos os tipos', _tipoProdutoSel == null, () => setState(() => _tipoProdutoSel = null),
          contagem: publicacoes.length),
      for (final c in codigos)
        _buildItemFiltro(
          nomes[c]!,
          _tipoProdutoSel == c,
          () => setState(() => _tipoProdutoSel = _tipoProdutoSel == c ? null : c),
          contagem: contagem[c],
        ),
      if (codigos.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(
            'As publicações ainda não têm tipo de produto.',
            style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
          ),
        ),
    ];
  }

  /// Seção PROJETO da barra lateral: busca pelo nome (quando há muitos projetos),
  /// lista com contagem e o projeto escolhido sempre visível.
  /// R9d: [publicacoes] já vem filtrada pelas outras seções; [todas] serve para manter o projeto escolhido.
  List<Widget> _buildFiltroProjeto(List<dynamic> publicacoes, List<dynamic> todas) {
    final opcoes = _opcoesProjeto(publicacoes);
    if (_projetoSel != null && !opcoes.any((p) => p.id == _projetoSel)) {
      // O projeto escolhido nunca some (aparece com 0), para poder ser desmarcado
      for (final p in _opcoesProjeto(todas)) {
        if (p.id == _projetoSel) opcoes.insert(0, _OpcaoProjeto(p.id, p.nome, 0));
      }
    }
    final termo = _buscaProjetoController.text.toLowerCase().trim();
    final encontrados = termo.isEmpty
        ? opcoes
        : opcoes.where((p) => p.nome.toLowerCase().contains(termo)).toList();

    var visiveis = termo.isEmpty ? encontrados.take(_maxProjetosVisiveis).toList() : encontrados;
    // O projeto escolhido nunca some da lista (ex.: veio do detalhe ou ficou fora da busca)
    if (_projetoSel != null && !visiveis.any((p) => p.id == _projetoSel)) {
      final escolhido = opcoes.where((p) => p.id == _projetoSel);
      if (escolhido.isNotEmpty) visiveis = [escolhido.first, ...visiveis];
    }
    final ocultos = encontrados.length - visiveis.where((p) => encontrados.contains(p)).length;

    return [
      _buildTituloSecaoFiltro('PROJETO'),
      if (opcoes.length > _maxProjetosVisiveis)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: SizedBox(
            height: 34,
            child: TextField(
              controller: _buscaProjetoController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: AppFonte.legenda),
              decoration: InputDecoration(
                hintText: 'Buscar projeto...',
                hintStyle: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                prefixIcon: const Icon(Icons.search, size: 16),
                prefixIconConstraints: const BoxConstraints(minWidth: 32),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
        ),
      _buildItemFiltro('Todos', _projetoSel == null, () => setState(() => _projetoSel = null),
          contagem: publicacoes.length),
      for (final p in visiveis)
        _buildItemFiltro(p.nome, _projetoSel == p.id, () => _selecionarProjeto(p.id), contagem: p.quantidade),
      if (opcoes.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(
            'Nenhum projeto com publicações.',
            style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
          ),
        )
      else if (termo.isNotEmpty && encontrados.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(
            'Nenhum projeto com esse nome.',
            style: TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
          ),
        )
      else if (ocultos > 0)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(
            '+ $ocultos projeto(s). Use a busca acima.',
            style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
          ),
        ),
    ];
  }

  Widget _buildTituloSecaoFiltro(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
      child: Text(
        titulo,
        style: const TextStyle(
          fontSize: AppFonte.legenda,
          fontWeight: FontWeight.bold,
          color: AppColors.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildItemFiltro(String rotulo, bool selecionado, VoidCallback onTap, {int? contagem, int recuo = 0}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        // recuo: níveis da cascata de áreas (área, subárea) ficam deslocados à direita
        padding: EdgeInsets.fromLTRB(4.0 + recuo * 14.0, 6.0, 4.0, 6.0),
        child: Row(
          children: [
            if (recuo > 0)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(Icons.subdirectory_arrow_right, size: 14, color: AppColors.textSecondary),
              ),
            Expanded(
              child: Text(
                rotulo,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppFonte.secundario,
                  fontWeight: selecionado ? FontWeight.bold : FontWeight.normal,
                  color: selecionado ? AppColors.greenDark : AppColors.textPrimary,
                ),
              ),
            ),
            if (contagem != null)
              Text(
                '$contagem',
                style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  // ==================== WIDGET DO CARD DE PUBLICAÇÃO ====================
  Widget _buildCardPublicacao(dynamic itemRaw) {
    final item = _toMap(itemRaw);
    final categoria = item['categoria'] ?? 'Geral';
    // Área exibida no card: o nível "Área" (ex.: Ciência da Computação); se não houver, a grande área
    final caminho = (item['areaCaminho'] as List<AreaConhecimento>?) ?? const <AreaConhecimento>[];
    final areaCard = caminho.length >= 2 ? caminho[1].nome : (caminho.isNotEmpty ? caminho.first.nome : null);
    final titulo = item['titulo'] ?? 'Sem título';
    // Só o primeiro nome do autor, como no detalhe (decisão do autor, 17/11)
    final nomeAutor = (item['autor'] ?? '').toString().trim();
    final autor = nomeAutor.isEmpty
        ? 'Autor não informado'
        : (nomeAutor == 'Autor institucional' ? nomeAutor : nomeAutor.split(RegExp(r'\s+')).first);
    final resumo = item['resumo'] ?? 'Sem descrição disponível.';
    final projeto = item['projeto'] ?? 'Projeto IFRS';
    final ano = item['ano'] ?? '2026';
    final id = item['id'] is int ? item['id'] as int : null;

    // O card inteiro abre o detalhe (D6, P12); faixa à esquerda na cor do tipo de projeto (H6)
    return _CardClicavel(
      rotulo: 'Abrir publicação: $titulo',
      corFaixa: AppColors.corTipoProjeto(categoria.toString()),
      onTap: id == null ? null : () => _abrirDetalhe(id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              // Duas classificações do sistema em cor; a área em cinza neutro (menos cores, H8)
              _buildBadge(categoria, AppColors.greenLight, AppColors.greenDark),
              if (item['tipoProdutoNome'] != null)
                _buildBadge(item['tipoProdutoNome'].toString(), AppColors.tipoProdutoFundo, AppColors.tipoProdutoTexto),
              if (areaCard != null) _buildBadge(areaCard, const Color(0xFFF1F5F9), const Color(0xFF475569)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            titulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: AppFonte.corpo,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$autor · $ano',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: AppFonte.legenda,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              resumo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: AppFonte.legenda,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // Pasta em traço fino: só o nome do projeto, sem repetir "Projeto" (H2)
              const Icon(Icons.folder_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  projeto.toString(),
                  semanticsLabel: 'Projeto: $projeto',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Ver detalhes →',
                style: TextStyle(
                  fontSize: AppFonte.legenda,
                  fontWeight: FontWeight.w600,
                  color: AppColors.greenDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String texto, Color bg, Color textoCor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: AppFonte.legenda,
          fontWeight: FontWeight.bold,
          color: textoCor,
        ),
      ),
    );
  }
}
/// Projeto que aparece no filtro do catálogo, com a quantidade de publicações.
class _OpcaoProjeto {
  final int id;
  final String nome;
  final int quantidade;
  const _OpcaoProjeto(this.id, this.nome, this.quantidade);
}

/// Card do catálogo clicável por inteiro (D6, P12), com:
/// - faixa de 4 px à esquerda na cor do tipo de projeto (reforço visual; o tipo também está escrito);
/// - sombra suave em duas camadas; com o mouse em cima, sobe 2 px e a sombra cresce (H1);
/// - contorno verde de 2 px ao receber foco pelo teclado (RNF-05). Enter ou espaço abrem o detalhe.
/// Usa InkResponse (e não InkWell) para não se confundir com os itens da barra lateral nos testes.
class _CardClicavel extends StatefulWidget {
  final String rotulo;
  final Color corFaixa;
  final VoidCallback? onTap;
  final Widget child;

  const _CardClicavel({required this.rotulo, required this.corFaixa, required this.onTap, required this.child});

  @override
  State<_CardClicavel> createState() => _CardClicavelState();
}

class _CardClicavelState extends State<_CardClicavel> {
  bool _foco = false;
  bool _mouse = false;

  @override
  Widget build(BuildContext context) {
    final raio = BorderRadius.circular(12);
    final borda = _foco
        ? const BorderSide(color: AppColors.greenPrimary, width: 2)
        : BorderSide(color: _mouse ? const Color(0xFFB9CDBF) : AppColors.cardBorda);
    return Semantics(
      button: true,
      label: widget.rotulo,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _mouse ? -2 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: raio,
          boxShadow: _mouse
              ? const [
                  BoxShadow(color: Color.fromRGBO(16, 24, 40, 0.10), blurRadius: 12, offset: Offset(0, 4)),
                  BoxShadow(color: Color.fromRGBO(16, 24, 40, 0.06), blurRadius: 4, offset: Offset(0, 2)),
                ]
              : const [
                  BoxShadow(color: Color.fromRGBO(16, 24, 40, 0.06), blurRadius: 2, offset: Offset(0, 1)),
                  BoxShadow(color: Color.fromRGBO(16, 24, 40, 0.04), blurRadius: 3, offset: Offset(0, 1)),
                ],
        ),
        child: Material(
          color: AppColors.cardBg,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: raio, side: borda),
          child: InkResponse(
            onTap: widget.onTap,
            onFocusChange: (v) => setState(() => _foco = v),
            onHover: (v) => setState(() => _mouse = v),
            containedInkWell: true,
            highlightShape: BoxShape.rectangle,
            borderRadius: raio,
            // Sem o tom cinza do Flutter ao passar o mouse/tocar (ficava preso depois do toque);
            // o destaque vem da elevação e da sombra (mouse) e do contorno verde (teclado)
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            highlightColor: Colors.transparent,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: widget.corFaixa),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                  child: widget.child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Seções de filtro do catálogo (R9d: filtro facetado).
enum _Secao { tipoProjeto, tipoProduto, area, projeto }
