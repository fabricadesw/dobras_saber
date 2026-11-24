import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/publicacao.dart';
import '../../providers/dashboard_provider.dart';
import '../publicacoes/publicacao_detail_screen.dart';
import '../../core/app_fonte.dart';
import '../../core/app_layout.dart';

/// Visão geral do sistema (administrador e professor).
/// Dados de GET /dashboard/estatisticas e GET /publicacoes/pendentes.
class DashboardScreen extends StatefulWidget {
  /// Abre a lista completa de publicações aguardando avaliação.
  final VoidCallback? onAbrirFila;

  /// Abre "Usuários" filtrado em pendentes. Nulo para quem não é admin
  /// (nesse caso o card de cadastros pendentes não aparece).
  final VoidCallback? onAbrirUsuariosPendentes;

  const DashboardScreen({super.key, this.onAbrirFila, this.onAbrirUsuariosPendentes});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _carregar());
  }

  Future<void> _carregar() => context.read<DashboardProvider>().carregarDashboard();

  Future<void> _abrirPublicacao(Publicacao pub) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PublicacaoDetailScreen(publicacaoId: pub.id)),
    );
    // A publicação pode ter sido aprovada/devolvida: atualiza os números
    if (mounted) _carregar();
  }

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();

    if (dash.carregando && dash.estatisticas == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.greenPrimary));
    }

    if (dash.erro != null && dash.estatisticas == null) {
      return _Erro(mensagem: dash.erro!, onTentarNovamente: _carregar);
    }

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Visão geral',
                  style: TextStyle(fontSize: AppFonte.tituloPagina, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              if (dash.carregando)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.greenPrimary),
                )
              else
                IconButton(
                  tooltip: 'Atualizar',
                  icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
                  onPressed: _carregar,
                ),
            ],
          ),
          const SizedBox(height: 20),

          // ---------------- Publicações por status ----------------
          const _TituloSecao('PUBLICAÇÕES'),
          _GradeCards(cards: [
            _CardNumero(
              rotulo: 'Total',
              valor: '${dash.numero('total_publicacoes')}',
              icone: Icons.article_outlined,
              cor: AppColors.greenDark,
            ),
            _CardNumero(
              rotulo: 'Aprovadas',
              valor: '${dash.porStatus('aprovado')}',
              icone: Icons.check_circle_outline,
              cor: AppColors.aprovado,
            ),
            _CardNumero(
              rotulo: 'Aguardando avaliação',
              valor: '${dash.porStatus('submetido')}',
              icone: Icons.hourglass_empty,
              cor: AppColors.submetido,
              onTap: widget.onAbrirFila,
            ),
            _CardNumero(
              rotulo: 'Em correção',
              valor: '${dash.porStatus('em_correcao')}',
              icone: Icons.reply,
              cor: AppColors.emCorrecao,
            ),
            _CardNumero(
              rotulo: 'Rascunhos',
              valor: '${dash.porStatus('rascunho')}',
              icone: Icons.edit_note,
              cor: AppColors.rascunho,
            ),
          ]),
          const SizedBox(height: 28),

          // ---------------- Cadastros pendentes (admin) ----------------
          if (widget.onAbrirUsuariosPendentes != null && dash.numero('usuarios_pendentes') > 0) ...[
            _CardNumero(
              rotulo: dash.numero('usuarios_pendentes') == 1
                  ? 'Cadastro de professor aguardando aprovação'
                  : 'Cadastros de professor aguardando aprovação',
              valor: '${dash.numero('usuarios_pendentes')}',
              icone: Icons.how_to_reg_outlined,
              cor: AppColors.submetido,
              onTap: widget.onAbrirUsuariosPendentes,
            ),
            const SizedBox(height: 28),
          ],

          // ---------------- Fila de revisão ----------------
          _FilaRevisao(
            total: dash.porStatus('submetido'),
            pendentes: dash.pendentes,
            onAbrirPublicacao: _abrirPublicacao,
            onVerTudo: widget.onAbrirFila,
          ),
          const SizedBox(height: 28),

          // ---------------- Sistema ----------------
          const _TituloSecao('SISTEMA'),
          _GradeCards(cards: [
            _CardNumero(
              rotulo: 'Usuários ativos',
              valor: '${dash.numero('total_usuarios')}',
              icone: Icons.people_outline,
              cor: const Color(0xFF1E56A0),
            ),
            _CardNumero(
              rotulo: 'Projetos',
              valor: '${dash.numero('total_projetos')}',
              icone: Icons.folder_outlined,
              cor: const Color(0xFF1E56A0),
            ),
            _CardNumero(
              rotulo: 'Categorias',
              valor: '${dash.numero('total_categorias')}',
              icone: Icons.label_outline,
              cor: const Color(0xFF1E56A0),
            ),
            _CardNumero(
              rotulo: 'Arquivos anexados',
              valor: '${dash.numero('total_produtos')}',
              icone: Icons.attach_file,
              cor: const Color(0xFF1E56A0),
            ),
            _CardNumero(
              rotulo: 'Espaço usado',
              valor: _formatarMb(dash.espacoMb),
              icone: Icons.dns_outlined,
              cor: const Color(0xFF1E56A0),
            ),
          ]),
        ],
      ),
    );
  }

  static String _formatarMb(double mb) {
    if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2).replaceAll('.', ',')} GB';
    return '${mb.toStringAsFixed(mb < 10 ? 2 : 1).replaceAll('.', ',')} MB';
  }
}

// =====================================================================
// Componentes
// =====================================================================

class _TituloSecao extends StatelessWidget {
  final String texto;
  const _TituloSecao(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: AppFonte.legenda,
          fontWeight: FontWeight.bold,
          color: AppColors.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Distribui os cards em colunas conforme a largura disponível.
class _GradeCards extends StatelessWidget {
  final List<Widget> cards;
  const _GradeCards({required this.cards});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const espaco = 12.0;
        final largura = constraints.maxWidth;
        final colunas = AppLayout.colunasCartoes(largura); // P17: regra única em app_layout.dart
        final larguraCard = (largura - espaco * (colunas - 1)) / colunas;
        return Wrap(
          spacing: espaco,
          runSpacing: espaco,
          children: [for (final c in cards) SizedBox(width: larguraCard, child: c)],
        );
      },
    );
  }
}

class _CardNumero extends StatelessWidget {
  final String rotulo;
  final String valor;
  final IconData icone;
  final Color cor;
  final VoidCallback? onTap;

  const _CardNumero({
    required this.rotulo,
    required this.valor,
    required this.icone,
    required this.cor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icone, color: cor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      valor,
                      style: const TextStyle(
                        fontSize: AppFonte.tituloPagina,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaRevisao extends StatelessWidget {
  final int total;
  final List<Publicacao> pendentes;
  final ValueChanged<Publicacao> onAbrirPublicacao;
  final VoidCallback? onVerTudo;

  const _FilaRevisao({
    required this.total,
    required this.pendentes,
    required this.onAbrirPublicacao,
    this.onVerTudo,
  });

  static String _haQuanto(DateTime data) {
    final dias = DateTime.now().difference(data).inDays;
    if (dias <= 0) return 'hoje';
    if (dias == 1) return 'há 1 dia';
    return 'há $dias dias';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                const Icon(Icons.fact_check_outlined, color: AppColors.submetido, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    total == 0 ? 'Fila de revisão' : 'Fila de revisão ($total)',
                    style: const TextStyle(fontSize: AppFonte.corpo, fontWeight: FontWeight.bold),
                  ),
                ),
                if (onVerTudo != null && total > 0)
                  Flexible(
                    child: TextButton(
                      onPressed: onVerTudo,
                      child: const Text('Ver fila completa', overflow: TextOverflow.ellipsis),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          if (pendentes.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nenhuma publicação aguardando avaliação.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            for (final pub in pendentes)
              ListTile(
                onTap: () => onAbrirPublicacao(pub),
                title: Text(pub.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${pub.autor?.nome ?? 'Autor desconhecido'} · enviada ${_haQuanto(pub.dataCriacao)}',
                  style: const TextStyle(fontSize: AppFonte.legenda),
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
          if (total > pendentes.length && pendentes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '+ ${total - pendentes.length} na fila',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _Erro extends StatelessWidget {
  final String mensagem;
  final VoidCallback onTentarNovamente;

  const _Erro({required this.mensagem, required this.onTentarNovamente});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text(mensagem, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onTentarNovamente,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
