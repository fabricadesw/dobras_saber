import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/publicacao.dart';
import '../../providers/auth_provider.dart';
import '../../providers/publicacao_provider.dart';
import '../../services/publicacao_service.dart' show EscopoPublicacoes;
import '../widgets/status_chip.dart';
import 'publicacao_detail_screen.dart';
import 'publicacao_form_screen.dart';
import '../../core/app_colors.dart';
import '../../core/app_fonte.dart';

class PublicacoesListScreen extends StatefulWidget {
  /// false quando a lista é exibida dentro do Painel (que já tem a própria barra)
  final bool mostrarAppBar;

  /// Status já selecionado ao abrir (ex.: 'submetido' na Fila de revisão)
  final String? statusInicial;

  /// Fila de revisão do professor: usa GET /publicacoes/pendentes, que traz só as
  /// publicações submetidas dos projetos da equipe dele (e as de projetos sem coordenador).
  final bool filaRevisao;

  const PublicacoesListScreen({
    super.key,
    this.mostrarAppBar = true,
    this.statusInicial,
    this.filaRevisao = false,
  });

  @override
  State<PublicacoesListScreen> createState() => _PublicacoesListScreenState();
}

class _PublicacoesListScreenState extends State<PublicacoesListScreen> {
  final _buscaController = TextEditingController();
  String? _statusFiltro;

  @override
  void initState() {
    super.initState();
    _statusFiltro = widget.statusInicial;
    WidgetsBinding.instance.addPostFrameCallback((_) => _filtrar());
  }

  /// Fila de revisão; senão: admin e professor veem todas as publicações; os demais, só as próprias.
  EscopoPublicacoes get _escopo {
    if (widget.filaRevisao) return EscopoPublicacoes.fila;
    return context.read<AuthProvider>().isGestor ? EscopoPublicacoes.gestao : EscopoPublicacoes.minhas;
  }

  /// A rota da fila não tem busca no servidor: na fila, a busca filtra a lista já carregada.
  List<Publicacao> _visiveis(List<Publicacao> publicacoes) {
    if (!widget.filaRevisao) return publicacoes;
    final termo = _buscaController.text.trim().toLowerCase();
    if (termo.isEmpty) return publicacoes;
    return publicacoes.where((p) {
      return p.titulo.toLowerCase().contains(termo) ||
          (p.resumo ?? '').toLowerCase().contains(termo) ||
          p.conteudo.toLowerCase().contains(termo) ||
          (p.autor?.nome ?? '').toLowerCase().contains(termo);
    }).toList();
  }

  void _filtrar() {
    context.read<PublicacaoProvider>().carregarPublicacoes(
          busca: _buscaController.text.trim(),
          status: _statusFiltro,
          escopo: _escopo,
        );
  }

  @override
  Widget build(BuildContext context) {
    final pubProvider = context.watch<PublicacaoProvider>();
    final lista = _visiveis(pubProvider.publicacoes);

    return Scaffold(
      appBar: widget.mostrarAppBar
          ? AppBar(
              title: Text(context.watch<AuthProvider>().isGestor ? "Todas as publicações" : "Minhas publicações"),
            )
          : null,
      floatingActionButton: widget.filaRevisao ? null : FloatingActionButton.extended(
        onPressed: () async {
          final res = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PublicacaoFormScreen()),
          );
          if (res == true) _filtrar();
        },
        icon: const Icon(Icons.add),
        label: const Text("Nova publicação"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Barra de Busca
            TextField(
              controller: _buscaController,
              decoration: InputDecoration(
                hintText: "Buscar por título ou conteúdo...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _buscaController.clear();
                    _filtrar();
                  },
                ),
              ),
              onChanged: widget.filaRevisao ? (_) => setState(() {}) : null,
              onSubmitted: (_) => _filtrar(),
            ),
            const SizedBox(height: 12),

            // Filtro por Status (a fila de revisão já mostra só as submetidas)
            if (widget.filaRevisao)
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Publicações enviadas para avaliação nos projetos da sua equipe.",
                  style: TextStyle(color: Colors.black54, fontSize: AppFonte.secundario),
                ),
              )
            else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip("Todos", null),
                  _buildFilterChip("Rascunho", "rascunho"),
                  _buildFilterChip("Submetido", "submetido"),
                  _buildFilterChip("Em correção", "em_correcao"),
                  _buildFilterChip("Aprovado", "aprovado"),
                  _buildFilterChip("Arquivado", "arquivado"),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Conteúdo Principal
            Expanded(
              child: pubProvider.carregando
                  ? const Center(child: CircularProgressIndicator())
                  : pubProvider.erro != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, color: Colors.red, size: 40),
                              const SizedBox(height: 8),
                              Text(pubProvider.erro!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _filtrar,
                                icon: const Icon(Icons.refresh),
                                label: const Text("Tentar novamente"),
                              ),
                            ],
                          ),
                        )
                  : lista.isEmpty
                      ? Center(
                          child: Text(widget.filaRevisao
                              ? "Nenhuma publicação aguardando sua avaliação."
                              : "Nenhuma publicação encontrada."),
                        )
                      : ListView.builder(
                          // Espaço no fim para o botão "Nova publicação" não cobrir o último item (H8)
                          padding: EdgeInsets.only(bottom: widget.filaRevisao ? 16 : 88),
                          itemCount: lista.length,
                          itemBuilder: (context, index) {
                            final pub = lista[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        pub.titulo,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: AppFonte.corpo,
                                        ),
                                      ),
                                    ),
                                    StatusChip(status: pub.status),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 8),
                                    if (pub.resumo != null)
                                      Text(
                                        pub.resumo!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    const SizedBox(height: 8),
                                    // Wrap: no celular o autor desce para baixo do tipo (RNF-02)
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 4,
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        if (pub.categoria != null)
                                          Chip(
                                            label: Text(pub.categoria!.nome),
                                            visualDensity: VisualDensity.compact,
                                          ),
                                        Text(
                                          "Autor: ${pub.autor?.nome ?? 'Desconhecido'}",
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: AppFonte.legenda,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                onTap: () async {
                                  final res = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PublicacaoDetailScreen(publicacaoId: pub.id),
                                    ),
                                  );
                                  if (res == true) _filtrar();
                                },
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String? statusValue) {
    final selected = _statusFiltro == statusValue;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (bool isSelected) {
          setState(() {
            _statusFiltro = isSelected ? statusValue : null;
          });
          _filtrar();
        },
      ),
    );
  }
}