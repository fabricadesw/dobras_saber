import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_resposta.dart';
import '../../core/app_colors.dart';
import '../../models/produto.dart';
import '../../models/publicacao.dart';
import '../../providers/auth_provider.dart';
import '../../providers/publicacao_provider.dart';
import '../../services/publicacao_service.dart';
import '../widgets/status_chip.dart';
import 'publicacao_form_screen.dart';
import '../../core/app_fonte.dart';
import '../../core/app_layout.dart';

class PublicacaoDetailScreen extends StatefulWidget {
  final int publicacaoId;

  /// Quando informado (catálogo público), o nome do projeto vira um link que
  /// volta ao catálogo filtrado por ele. Nas telas do painel fica nulo.
  final ValueChanged<int>? onVerProjeto;

  const PublicacaoDetailScreen({super.key, required this.publicacaoId, this.onVerProjeto});

  @override
  State<PublicacaoDetailScreen> createState() => _PublicacaoDetailScreenState();
}

class _PublicacaoDetailScreenState extends State<PublicacaoDetailScreen> {
  final _service = PublicacaoService();
  final _parecerController = TextEditingController();
  Publicacao? _publicacao;
  bool _carregando = true;

  // Avisa a tela anterior (lista) que algo mudou e ela precisa recarregar
  bool _alterou = false;

  /// Abre o formulário em modo de edição; ao voltar salvo, recarrega o detalhe.
  Future<void> _editar(Publicacao pub) async {
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PublicacaoFormScreen(publicacao: pub)),
    );
    if (salvou == true && mounted) {
      _alterou = true;
      _carregar();
    }
  }

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _parecerController.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final pub = await _service.obterPublicacao(widget.publicacaoId);
      if (mounted) {
        setState(() {
          _publicacao = pub;
          _carregando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensagemDeErro(e))),
        );
        Navigator.pop(context);
      }
    }
  }

  /// Abre o arquivo: na web em outra aba; no celular/desktop, no aplicativo padrão do sistema.
  Future<void> _abrirArquivo(Produto arquivo) async {
    bool ok = false;
    try {
      ok = await launchUrl(
        Uri.parse(arquivo.url),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) _mostrarErro('Não foi possível abrir "${arquivo.nomeOriginal}".');
  }

  Future<void> _arquivar(Publicacao pub) async {
    final motivoController = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialogo) => AlertDialog(
          title: const Text("Arquivar publicação"),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "A publicação sai do catálogo público e fica congelada (sem edição nem exclusão) "
                  "até ser desarquivada. O motivo fica visível para o autor, professores e administração.",
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: motivoController,
                  maxLines: 3,
                  autofocus: true,
                  onChanged: (_) => setStateDialogo(() {}),
                  decoration: const InputDecoration(
                    labelText: "Motivo do arquivamento *",
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
            ElevatedButton.icon(
              icon: const Icon(Icons.archive_outlined, size: 18),
              label: const Text("Arquivar"),
              onPressed: motivoController.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, motivoController.text.trim()),
            ),
          ],
        ),
      ),
    );
    // O controller não é descartado aqui: o diálogo ainda pode estar animando o fechamento
    // e usá-lo; ele é liberado junto com o diálogo.
    if (motivo == null || !mounted) return;
    try {
      await _service.arquivarPublicacao(pub.id, motivo);
      if (!mounted) return;
      _alterou = true;
      _carregar();
    } catch (e) {
      if (mounted) _mostrarErro(mensagemDeErro(e));
    }
  }

  Future<void> _desarquivar(Publicacao pub) async {
    try {
      await _service.desarquivarPublicacao(pub.id);
      if (!mounted) return;
      _alterou = true;
      _carregar();
    } catch (e) {
      if (mounted) _mostrarErro(mensagemDeErro(e));
    }
  }

  Future<void> _excluir(Publicacao pub) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Excluir publicação"),
        content: Text(
          'Excluir "${pub.titulo}"?\n\n'
          'A publicação e os arquivos anexados serão apagados de vez. Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancelar")),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text("Excluir"),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _service.excluirPublicacao(pub.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Publicação "${pub.titulo}" excluída.')),
      );
      Navigator.pop(context, true); // volta à lista, que recarrega
    } catch (e) {
      if (mounted) _mostrarErro(mensagemDeErro(e));
    }
  }

  void _mostrarErro(String? mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text((mensagem ?? 'Não foi possível concluir a ação.').replaceAll('Exception: ', '')),
        backgroundColor: Colors.red.shade700,
      ),
    );
  }

  /// Confirmação antes de enviar para avaliação (mesmo texto do formulário).
  Future<bool> _confirmarEnvio() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enviar para avaliação?'),
        content: const Text(
          'A publicação será enviada ao professor. Depois de enviada, '
          'você não poderá alterá-la até que ela seja avaliada.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Revisar mais')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enviar')),
        ],
      ),
    );
    return confirmou == true;
  }

  void _exibirDialogoAvaliacao(String acao) {
    _parecerController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(acao == 'aprovar' ? "Aprovar publicação" : "Devolver para correção"),
        content: TextField(
          controller: _parecerController,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: acao == 'devolver'
                ? "Explique o que o estudante precisa ajustar (obrigatório)..."
                : "Comentário opcional sobre a aprovação...",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () async {
              // Obtém a instância do provider e os dados antes de fechar o diálogo
              final provider = context.read<PublicacaoProvider>();
              final parecer = _parecerController.text.trim();
              
              Navigator.pop(ctx);

              final ok = await provider.avaliarPublicacao(
                widget.publicacaoId,
                acao,
                parecer,
              );
              
              if (!mounted) return;
              if (ok) {
                _alterou = true;
                _carregar();
              } else {
                _mostrarErro(provider.erro);
              }
            },
            child: const Text("Confirmar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (_carregando) {
      return Scaffold(
        appBar: AppBar(title: const Text("Detalhes")),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final pub = _publicacao!;
    // Só o autor submete; só o professor avalia (RN-07: o admin não avalia).
    final isAutor = auth.email != null && pub.autor?.email == auth.email;
    // Equipe do projeto (mesma regra da API): só coordenador e colaboradores avaliam e
    // editam; projeto ainda sem coordenador aceita qualquer professor (transição).
    final profDaEquipe = auth.isProfessor && (pub.projeto?.professorPodeAtuar(auth.usuarioId) ?? true);
    final podeAvaliar = profDaEquipe;
    // Editar: o autor só em rascunho ou devolvida; admin sempre; professor só nos projetos da sua equipe.
    // Projeto arquivado: publicações congeladas para todos (desarquive o projeto para corrigir).
    final projetoArquivado = pub.projeto?.arquivado ?? false;
    // Publicação arquivada também fica congelada (desarquive para alterar ou excluir).
    final congelada = projetoArquivado || pub.arquivada;
    final podeEditar = !congelada && ((isAutor && pub.editavelPeloAutor) || auth.isAdmin || profDaEquipe);
    // Excluir (descartar): mesma regra da edição — o autor só em rascunho/devolvida.
    final podeExcluir = podeEditar;
    // Arquivar/desarquivar aprovada (RN-06): professores da equipe e admin.
    final podeArquivar = !projetoArquivado && (auth.isAdmin || profDaEquipe);

    // Formatando o dia e mês para exibição com 2 dígitos (ex: 05/04/2026)
    final dia = pub.dataCriacao.day.toString().padLeft(2, '0');
    final mes = pub.dataCriacao.month.toString().padLeft(2, '0');
    final ano = pub.dataCriacao.year;

    return Scaffold(
      appBar: AppBar(
        title: Text(pub.titulo),
        // Volta informando se houve alteração, para a lista recarregar
        leading: BackButton(onPressed: () => Navigator.pop(context, _alterou)),
        actions: [
          if (podeEditar)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => _editar(pub),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar'),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // CABEÇALHO (D5; referência: protótipo do Figma)
                _cabecalho(pub, auth, projetoArquivado, "$dia/$mes/$ano"),
                const SizedBox(height: 16),

                if (pub.arquivada) ...[
                  _avisoArquivada(pub),
                  const SizedBox(height: 16),
                ],
                // Parecer: visível só para quem a API envia (RN-10)
                if (pub.parecerProfessor != null && pub.parecerProfessor!.isNotEmpty) ...[
                  _caixaParecer(pub),
                  const SizedBox(height: 16),
                ],

                // AÇÕES (mesmas regras de antes)
                ..._acoes(
                  pub,
                  isAutor: isAutor,
                  podeAvaliar: podeAvaliar,
                  podeArquivar: podeArquivar,
                  podeExcluir: podeExcluir,
                ),

                // ABAS: Resumo e conteúdo · Instruções de uso · Arquivos (n)
                _abas(pub),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- Partes da tela (D5) ----------------

  static const _tituloSecao = TextStyle(
    fontSize: AppFonte.tituloSecao,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  Widget _selo(String texto, {required Color fundo, required Color cor, String? semantica}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(20)),
      child: Text(
        texto,
        semanticsLabel: semantica,
        style: TextStyle(fontSize: AppFonte.legenda, fontWeight: FontWeight.bold, color: cor),
      ),
    );
  }

  Widget _linhaInfo(IconData icone, Widget conteudo) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icone, size: 16, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 8),
          Expanded(child: conteudo),
        ],
      ),
    );
  }

  Widget _cabecalho(Publicacao pub, AuthProvider auth, bool projetoArquivado, String data) {
    final nomeAutor = (pub.autor?.nome ?? '').trim();
    final primeiroNome = nomeAutor.isEmpty ? 'Autor desconhecido' : nomeAutor.split(RegExp(r'\s+')).first;
    final inicial = primeiroNome.isEmpty ? '?' : primeiroNome[0].toUpperCase();
    // Privacidade (LGPD, minimização): e-mail do autor só para quem entrou no sistema
    final mostrarEmail = auth.email != null && (pub.autor?.email ?? '').isNotEmpty;
    const info = TextStyle(fontSize: AppFonte.secundario, color: AppColors.textSecondary);
    final projeto = pub.projeto;
    final tipoProjeto = projeto?.categoriaNome ?? pub.categoria?.nome;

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
          // Selos: status, tipo de projeto e tipo de produto (RN-14)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(status: pub.status),
              if (tipoProjeto != null)
                _selo(tipoProjeto,
                    fundo: AppColors.greenLight, cor: AppColors.greenDark, semantica: 'Tipo de projeto: $tipoProjeto'),
              if (pub.tipoProdutoNome != null)
                _selo(pub.tipoProdutoNome!,
                    fundo: AppColors.tipoProdutoFundo,
                    cor: AppColors.tipoProdutoTexto,
                    semantica: 'Tipo de produto: ${pub.tipoProdutoNome}'),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text(
              pub.titulo,
              style: const TextStyle(
                fontSize: AppFonte.tituloPagina,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Autor: círculo com a inicial + só o primeiro nome (decisão do autor, 17/11) + data
          Row(
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.greenLight,
                  child: Text(
                    inicial,
                    style: const TextStyle(
                      fontSize: AppFonte.corpo,
                      fontWeight: FontWeight.bold,
                      color: AppColors.greenDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      primeiroNome,
                      semanticsLabel: 'Autor: $primeiroNome',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    Text(
                      mostrarEmail ? '${pub.autor!.email} · Criado em $data' : 'Criado em $data',
                      style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Projeto, equipe e área (herdados do projeto)
          if (projeto != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 16, color: AppColors.border),
            _linhaInfo(
              Icons.folder_outlined,
              widget.onVerProjeto == null
                  ? Text("Projeto: ${projeto.nome}",
                      style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary))
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: Tooltip(
                        message: 'Ver todas as publicações deste projeto',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(4),
                          onTap: () {
                            widget.onVerProjeto!(projeto.id);
                            Navigator.pop(context, _alterou);
                          },
                          child: Text(
                            "Projeto: ${projeto.nome}",
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              color: AppColors.greenDark,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            if (projetoArquivado)
              _linhaInfo(
                Icons.archive_outlined,
                const Text(
                  'Projeto arquivado: esta publicação está congelada e não pode ser alterada.',
                  style: TextStyle(
                      fontSize: AppFonte.secundario, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                ),
              ),
            if (projeto.coordenador != null)
              _linhaInfo(
                Icons.person_outline,
                Text(
                  projeto.colaboradores.isEmpty
                      ? 'Coordenador: ${projeto.coordenador!.nome}'
                      : 'Coordenador: ${projeto.coordenador!.nome} · Colaboradores: '
                          '${projeto.colaboradores.map((c) => c.nome).join(', ')}',
                  style: info,
                ),
              ),
            if (projeto.areaCaminho.isNotEmpty)
              _linhaInfo(Icons.account_tree_outlined, Text(projeto.areaTexto, style: info)),
          ],
        ],
      ),
    );
  }

  Widget _avisoArquivada(Publicacao pub) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.arquivado.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.arquivado.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.archive_outlined, size: 18, color: AppColors.arquivadoTexto),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Publicação arquivada — fora do catálogo público",
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.arquivadoTexto),
                ),
              ),
            ],
          ),
          if ((pub.motivoArquivamento ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text("Motivo: ${pub.motivoArquivamento}", style: const TextStyle(color: AppColors.textPrimary)),
          ],
        ],
      ),
    );
  }

  Widget _caixaParecer(Publicacao pub) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.submetido.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.submetido.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            // Depois de reenviada/aprovada, o parecer exibido é o da avaliação anterior
            pub.status == 'em_correcao' ? "Parecer do professor:" : "Último parecer do professor:",
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.submetidoTexto),
          ),
          const SizedBox(height: 8),
          Text(pub.parecerProfessor!, style: const TextStyle(color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  List<Widget> _acoes(
    Publicacao pub, {
    required bool isAutor,
    required bool podeAvaliar,
    required bool podeArquivar,
    required bool podeExcluir,
  }) {
    final botoes = <Widget>[
      // Devolvida: atalho para corrigir o que o professor pediu
      if (isAutor && pub.status == 'em_correcao')
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.edit_note),
            label: const Text("Refazer"),
            onPressed: () => _editar(pub),
          ),
        ),
      if (isAutor && (pub.status == 'rascunho' || pub.status == 'em_correcao'))
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade800),
            icon: const Icon(Icons.send_outlined),
            label: const Text("Enviar para avaliação"),
            onPressed: () async {
              // Mesma confirmação do formulário (heurísticas H4 e H5)
              if (!await _confirmarEnvio()) return;
              if (!mounted) return;
              final provider = context.read<PublicacaoProvider>();
              final ok = await provider.submeterPublicacao(pub.id);
              if (!mounted) return;
              if (ok) {
                _alterou = true;
                _carregar();
              } else {
                _mostrarErro(provider.erro);
              }
            },
          ),
        ),
      if (podeAvaliar && pub.status == 'submetido')
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                icon: const Icon(Icons.reply),
                label: const Text("Devolver"),
                onPressed: () => _exibirDialogoAvaliacao('devolver'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text("Aprovar"),
                onPressed: () => _exibirDialogoAvaliacao('aprovar'),
              ),
            ),
          ],
        ),
      // ARQUIVAR / DESARQUIVAR (RN-06) — professores da equipe e admin
      if (podeArquivar && pub.status == 'aprovado')
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.archive_outlined),
            label: const Text("Arquivar (tirar do catálogo)"),
            onPressed: () => _arquivar(pub),
          ),
        ),
      if (podeArquivar && pub.arquivada)
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.unarchive_outlined),
            label: const Text("Desarquivar (voltar ao catálogo)"),
            onPressed: () => _desarquivar(pub),
          ),
        ),
      // EXCLUIR (descartar = excluir de vez, sem registro)
      if (podeExcluir)
        SizedBox(
          width: double.infinity,
          height: 48,
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            icon: const Icon(Icons.delete_outline),
            label: const Text("Excluir"),
            onPressed: () => _excluir(pub),
          ),
        ),
    ];
    if (botoes.isEmpty) return const [];
    return [
      for (final b in botoes) ...[b, const SizedBox(height: 12)],
      const SizedBox(height: 8),
    ];
  }

  /// Abas no lugar das seções empilhadas (H8). O conteúdo fica na mesma rolagem da página
  /// (sem rolagem dentro de rolagem), o que ajuda no celular e no zoom de 200%.
  Widget _abas(Publicacao pub) {
    final instrucoes = (pub.instrucoesUso ?? '').trim();
    return DefaultTabController(
      length: 3,
      child: Builder(builder: (context) {
        final controle = DefaultTabController.of(context);
        // Celular (RNF-02): abas dividem a largura, com rótulos curtos, todas visíveis sem rolar
        final celular = AppLayout.ehCelular(context);
        return Container(
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TabBar(
                isScrollable: !celular,
                tabAlignment: celular ? TabAlignment.fill : TabAlignment.start,
                labelColor: AppColors.greenDark,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.greenDark,
                labelStyle: const TextStyle(fontSize: AppFonte.secundario, fontWeight: FontWeight.w600),
                tabs: [
                  Tab(text: celular ? 'Resumo' : 'Resumo e conteúdo'),
                  Tab(text: celular ? 'Instruções' : 'Instruções de uso'),
                  Tab(text: 'Arquivos (${pub.produtos.length})'),
                ],
              ),
              const Divider(height: 1, color: AppColors.border),
              Padding(
                padding: const EdgeInsets.all(20),
                child: AnimatedBuilder(
                  animation: controle,
                  builder: (context, _) => switch (controle.index) {
                    0 => _abaResumo(pub),
                    1 => _abaInstrucoes(instrucoes),
                    _ => _abaArquivos(pub),
                  },
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _abaResumo(Publicacao pub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: const Text("Resumo", style: _tituloSecao)),
        const SizedBox(height: 8),
        Text(
          (pub.resumo ?? '').trim().isEmpty ? "Sem resumo disponível." : pub.resumo!,
          style: const TextStyle(color: AppColors.textPrimary, height: 1.5),
        ),
        const SizedBox(height: 20),
        Semantics(header: true, child: const Text("Conteúdo", style: _tituloSecao)),
        const SizedBox(height: 8),
        SelectableText(
          pub.conteudo,
          style: const TextStyle(fontSize: AppFonte.corpo, height: 1.6, color: AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _abaInstrucoes(String instrucoes) {
    if (instrucoes.isEmpty) {
      return const Text(
        'Nenhuma instrução cadastrada.',
        style: TextStyle(color: AppColors.textSecondary),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.greenLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.greenDark.withValues(alpha: 0.3)),
      ),
      child: SelectableText(
        instrucoes,
        style: const TextStyle(fontSize: AppFonte.corpo, height: 1.5, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _abaArquivos(Publicacao pub) {
    final logado = context.read<AuthProvider>().autenticado;
    if (pub.produtos.isEmpty) {
      return const Text("Nenhum arquivo anexado.", style: TextStyle(color: AppColors.textSecondary));
    }
    return Column(
      children: [
        for (final arquivo in pub.produtos)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: AppColors.border),
            ),
            child: ListTile(
              leading: const Icon(Icons.insert_drive_file_outlined),
              title: Text(arquivo.nomeOriginal, overflow: TextOverflow.ellipsis),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    [if (arquivo.extensao.isNotEmpty) arquivo.extensao.toUpperCase(), arquivo.tamanhoFormatado].join(' · '),
                  ),
                  // RN-08: data do aceite da declaração de autorização, só para quem está logado
                  if (logado && arquivo.autorizacaoDivulgacaoEm != null)
                    Text(
                      'Autorização de divulgação aceita em ${Produto.formatarData(arquivo.autorizacaoDivulgacaoEm!)}',
                      style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                    ),
                ],
              ),
              // Celular (RNF-02): só o ícone, com a dica "Abrir / baixar" (o botão com texto
              // ocupava a linha inteira e o Flutter recusava o layout); demais telas: botão com texto
              trailing: AppLayout.ehCelular(context)
                  ? IconButton(
                      tooltip: 'Abrir / baixar',
                      onPressed: () => _abrirArquivo(arquivo),
                      icon: const Icon(Icons.open_in_new, color: AppColors.greenDark),
                    )
                  : TextButton.icon(
                      onPressed: () => _abrirArquivo(arquivo),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Abrir / baixar'),
                    ),
            ),
          ),
      ],
    );
  }
}
