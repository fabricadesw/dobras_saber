import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_resposta.dart';
import '../../core/app_colors.dart';
import '../../models/area_conhecimento.dart';
import '../../models/categoria.dart';
import '../../models/produto.dart';
import '../../models/projeto.dart';
import '../../models/publicacao.dart';
import '../../models/tipo_produto.dart';
import '../../providers/auth_provider.dart';
import '../../services/categoria_service.dart';
import '../../services/projeto_service.dart';
import '../../services/publicacao_service.dart';
import '../../services/tipo_produto_service.dart';
import '../../core/app_fonte.dart';
import '../widgets/bloco_formulario.dart';

/// Arquivo escolhido no formulário que ainda não foi enviado ao servidor.
class _ArquivoNovo {
  final String nome;
  final List<int> bytes;
  _ArquivoNovo(this.nome, this.bytes);
}

/// Nova publicação ou edição de uma existente.
///
/// Toda publicação pertence a um projeto (RN-01) e herda dele o tipo
/// (Ensino, Pesquisa, Extensão, Indissociável) e a área do conhecimento.
/// O bloco "Encontre o projeto" ajuda o estudante a achar o projeto certo
/// filtrando por tipo, grande área, área e nome.
///
/// Botões:
/// - **Salvar rascunho**: guarda as alterações; a publicação continua no mesmo status.
/// - **Enviar para avaliação**: pede confirmação, salva e submete ao professor.
///   Aparece para o autor, quando a publicação é nova, rascunho ou devolvida.
class PublicacaoFormScreen extends StatefulWidget {
  /// Nula = nova publicação.
  final Publicacao? publicacao;

  const PublicacaoFormScreen({super.key, this.publicacao});

  @override
  State<PublicacaoFormScreen> createState() => _PublicacaoFormScreenState();
}

class _PublicacaoFormScreenState extends State<PublicacaoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _resumoController = TextEditingController();
  final _conteudoController = TextEditingController();
  final _instrucoesController = TextEditingController(); // opcional (D5)
  final _buscaProjetoController = TextEditingController();

  final _pubService = PublicacaoService();
  final _catService = CategoriaService();
  final _projService = ProjetoService();

  List<Categoria> _tipos = [];
  // Tipo de produto (RN-14): lista fixa vinda da API; obrigatório para salvar
  final _tipoProdutoService = TipoProdutoService();
  List<TipoProduto> _tiposProduto = [];
  String? _tipoProduto;
  // Publicação antiga, criada antes da classificação por tipo de produto
  bool get _tipoPendente => widget.publicacao != null && widget.publicacao!.tipoProduto == null;
  // Só projetos classificados e em andamento podem receber publicações novas
  List<Projeto> _projetosDisponiveis = [];
  bool _carregandoProjetos = true;
  String? _erroCarga;

  // Filtros do "Encontre o projeto"
  int? _tipoFiltro;
  String? _grandeAreaFiltro;
  String? _areaFiltro;

  Projeto? _projetoSelecionado;
  bool _tentouSalvar = false;
  bool _salvando = false;

  /// Id da publicação já gravada (edição, ou nova que já foi salva uma vez).
  /// Evita criar a publicação duas vezes se o envio falhar depois de salvar.
  int? _idSalvo;

  bool get _edicao => widget.publicacao != null;

  // Arquivos: os que já estão no servidor, os marcados para remover e os novos.
  // Nada é enviado/removido até o usuário clicar em Salvar ou Enviar.
  final List<Produto> _arquivosAtuais = [];
  final List<Produto> _arquivosRemovidos = [];
  final List<_ArquivoNovo> _arquivosNovos = [];

  // RN-08: arquivos novos só são enviados com a declaração de autorização de divulgação
  bool _autorizacaoDivulgacao = false;

  // P02 (H3, H5): aviso antes de sair com alterações não salvas.
  // "Retrato" do formulário quando abriu (ou quando foi salvo pela última vez).
  late String _estadoSalvo;

  /// Resumo de tudo o que o usuário pode alterar no formulário.
  String _estadoAtual() => [
        _tituloController.text,
        _resumoController.text,
        _conteudoController.text,
        _instrucoesController.text,
        _tipoProduto ?? '',
        _projetoSelecionado?.id ?? '',
        _arquivosNovos.length,
        _arquivosRemovidos.length,
      ].join('\u0000');

  bool get _temAlteracoes => _estadoAtual() != _estadoSalvo;

  /// Pergunta se o usuário quer mesmo sair e perder o que não foi salvo.
  Future<void> _tentarSair() async {
    if (!_temAlteracoes) {
      Navigator.pop(context);
      return;
    }
    final descartar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Descartar alterações?'),
        content: const Text(
          'Você fez alterações que ainda não foram salvas. Se sair agora, elas serão perdidas.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Continuar editando')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (descartar == true && mounted) Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    final pub = widget.publicacao;
    if (pub != null) {
      _tituloController.text = pub.titulo;
      _resumoController.text = pub.resumo ?? '';
      _conteudoController.text = pub.conteudo;
      _instrucoesController.text = pub.instrucoesUso ?? '';
      _tipoProduto = pub.tipoProduto;
      // Publicações antigas sem projeto precisam escolher um ao serem editadas
      _projetoSelecionado = pub.projeto;
      _idSalvo = pub.id;
      _arquivosAtuais.addAll(pub.produtos);
    }
    _estadoSalvo = _estadoAtual();
    _carregarAuxiliares();
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _resumoController.dispose();
    _conteudoController.dispose();
    _instrucoesController.dispose();
    _buscaProjetoController.dispose();
    super.dispose();
  }

  Future<void> _carregarAuxiliares() async {
    setState(() {
      _carregandoProjetos = true;
      _erroCarga = null;
    });
    try {
      final resultados = await Future.wait([
        _catService.listarCategorias(),
        _projService.listarProjetos(),
        _tipoProdutoService.listar(),
      ]);
      if (!mounted) return;
      final projetos = (resultados[1] as List<Projeto>)
          .where((p) => p.classificacaoCompleta && p.status == 'em_andamento')
          .toList()
        ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
      setState(() {
        _tipos = resultados[0] as List<Categoria>;
        _projetosDisponiveis = projetos;
        _tiposProduto = resultados[2] as List<TipoProduto>;
        _carregandoProjetos = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _erroCarga = mensagemDeErro(e);
          _carregandoProjetos = false;
        });
      }
    }
  }

  // ---------------- Filtros ----------------

  /// Projetos que passam pelos filtros escolhidos.
  List<Projeto> get _projetosFiltrados {
    final termo = _buscaProjetoController.text.trim().toLowerCase();
    return _projetosDisponiveis.where((p) {
      final caminho = p.areaCaminho;
      if (_tipoFiltro != null && p.categoriaId != _tipoFiltro) return false;
      if (_grandeAreaFiltro != null && (caminho.isEmpty || caminho[0].codigo != _grandeAreaFiltro)) return false;
      if (_areaFiltro != null && (caminho.length < 2 || caminho[1].codigo != _areaFiltro)) return false;
      if (termo.isNotEmpty &&
          !p.nome.toLowerCase().contains(termo) &&
          !(p.descricao ?? '').toLowerCase().contains(termo) &&
          !p.areaTexto.toLowerCase().contains(termo)) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Opções de um nível de área (0 = grande área, 1 = área) que têm projetos disponíveis.
  /// Assim o estudante só vê áreas onde realmente existe projeto para escolher.
  List<AreaConhecimento> _opcoesArea(int nivel) {
    final itens = <String, AreaConhecimento>{};
    for (final p in _projetosDisponiveis) {
      if (_tipoFiltro != null && p.categoriaId != _tipoFiltro) continue;
      final caminho = p.areaCaminho;
      if (caminho.length <= nivel) continue;
      if (nivel == 1 && caminho[0].codigo != _grandeAreaFiltro) continue;
      itens[caminho[nivel].codigo] = caminho[nivel];
    }
    return itens.values.toList()..sort((a, b) => a.nome.compareTo(b.nome));
  }

  void _limparFiltros() {
    setState(() {
      _tipoFiltro = null;
      _grandeAreaFiltro = null;
      _areaFiltro = null;
      _buscaProjetoController.clear();
    });
  }

  bool get _temFiltro =>
      _tipoFiltro != null ||
      _grandeAreaFiltro != null ||
      _areaFiltro != null ||
      _buscaProjetoController.text.trim().isNotEmpty;

  // ---------------- Salvar ----------------

  /// "Enviar para avaliação" aparece para o autor com a publicação nova, em rascunho ou devolvida.
  /// Professor e admin editando a publicação de outra pessoa só salvam (o status não muda).
  bool _podeEnviar(AuthProvider auth) {
    final pub = widget.publicacao;
    if (pub == null) return true;
    final souAutor = auth.email != null && pub.autor?.email == auth.email;
    return souAutor && pub.editavelPeloAutor;
  }

  /// Grava a publicação (cria ou atualiza). Devolve o id.
  Future<int> _persistir() async {
    final titulo = _tituloController.text.trim();
    final resumo = _resumoController.text.trim();
    final conteudo = _conteudoController.text.trim();
    final instrucoes = _instrucoesController.text.trim();
    if (_idSalvo == null) {
      final criada = await _pubService.criarPublicacao(
        titulo: titulo,
        resumo: resumo,
        conteudo: conteudo,
        instrucoesUso: instrucoes.isEmpty ? null : instrucoes,
        tipoProduto: _tipoProduto,
        projetoId: _projetoSelecionado!.id, // o tipo é herdado do projeto
      );
      _idSalvo = criada.id;
    } else {
      await _pubService.atualizarPublicacao(
        id: _idSalvo!,
        titulo: titulo,
        resumo: resumo.isEmpty ? null : resumo,
        conteudo: conteudo,
        instrucoesUso: instrucoes, // vazio apaga
        tipoProduto: _tipoProduto,
        projetoId: _projetoSelecionado!.id,
      );
    }

    // Arquivos: cada operação que dá certo sai da fila, para que uma nova
    // tentativa (depois de um erro) não repita o que já foi feito.
    final id = _idSalvo!;
    while (_arquivosRemovidos.isNotEmpty) {
      await _pubService.removerArquivo(_arquivosRemovidos.first.id);
      _arquivosRemovidos.removeAt(0);
    }
    while (_arquivosNovos.isNotEmpty) {
      final novo = _arquivosNovos.first;
      final produto = await _pubService.anexarArquivo(id, novo.bytes, novo.nome);
      _arquivosNovos.removeAt(0);
      if (mounted) setState(() => _arquivosAtuais.add(produto));
    }
    return id;
  }

  /// Abre o seletor do sistema (aceita vários arquivos de uma vez).
  /// file_picker 13: pickFiles devolve lista vazia se o usuário cancelar,
  /// e o conteúdo é lido com readAsBytes() (funciona também na web).
  Future<void> _escolherArquivos() async {
    final arquivos = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: Produto.extensoesPermitidas,
    );
    if (arquivos.isEmpty) return;

    const limite = Produto.tamanhoMaximoMb * 1024 * 1024;
    final aceitos = <_ArquivoNovo>[];
    final recusados = <String>[];
    for (final arquivo in arquivos) {
      try {
        final bytes = await arquivo.readAsBytes();
        if (bytes.length > limite) {
          recusados.add('"${arquivo.name}" passa de ${Produto.tamanhoMaximoMb} MB');
        } else if (bytes.isEmpty) {
          recusados.add('"${arquivo.name}" está vazio');
        } else {
          aceitos.add(_ArquivoNovo(arquivo.name, bytes));
        }
      } catch (_) {
        recusados.add('não foi possível ler "${arquivo.name}"');
      }
    }
    if (!mounted) return;
    if (aceitos.isNotEmpty) setState(() => _arquivosNovos.addAll(aceitos));
    if (recusados.isNotEmpty) {
      _mostrarErro(Exception('Arquivo(s) não adicionado(s): ${recusados.join('; ')}.'));
    }
  }

  /// Valida o formulário e o projeto. Devolve true se pode gravar.
  bool _validar() {
    setState(() => _tentouSalvar = true);
    final formOk = _formKey.currentState!.validate();
    final autorizacaoOk = _arquivosNovos.isEmpty || _autorizacaoDivulgacao;
    return formOk && _projetoSelecionado != null && _tipoProduto != null && autorizacaoOk;
  }

  void _mostrarErro(Object e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagemDeErro(e)), backgroundColor: Colors.red.shade700),
    );
  }

  Future<void> _salvar() async {
    if (!_validar()) return;
    setState(() => _salvando = true);
    try {
      await _persistir();
      _estadoSalvo = _estadoAtual();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _mostrarErro(e);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _enviar() async {
    if (!_validar()) return;
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enviar para avaliação?'),
        content: const Text(
          'A publicação será salva e enviada ao professor. Depois de enviada, '
          'você não poderá alterá-la até que ela seja avaliada.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Revisar mais')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enviar')),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    setState(() => _salvando = true);
    try {
      final id = await _persistir();
      // Já está salvo: se o envio falhar, sair não perde nada
      _estadoSalvo = _estadoAtual();
      await _pubService.submeterParaRevisao(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publicação enviada para avaliação.'), backgroundColor: AppColors.greenDark),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _mostrarErro(e);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  // ---------------- Interface ----------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final pub = widget.publicacao;
    final parecer = pub?.parecerProfessor;
    final devolvida = pub?.status == 'em_correcao';

    // Voltar (seta da barra, botão do navegador ou do celular) passa por _tentarSair.
    // Navigator.pop chamado depois de salvar não é bloqueado.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tentarSair();
      },
      child: Scaffold(
      appBar: AppBar(title: Text(_edicao ? "Editar publicação" : "Nova publicação")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Preencha os dados do produto desenvolvido no projeto. Campos com * são obrigatórios.',
                      style: TextStyle(fontSize: AppFonte.secundario, color: AppColors.textSecondary),
                    ),
                  ),
                  // Enquanto corrige, o estudante vê o que o professor pediu
                  if (devolvida && parecer != null && parecer.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'O professor pediu estes ajustes:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                          ),
                          const SizedBox(height: 6),
                          Text(parecer),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  // Formulário em blocos numerados (D4; referência: protótipo do Figma)
                  _blocoProjeto(),
                  const SizedBox(height: 20),
                  BlocoFormulario(
                    numero: 2,
                    titulo: 'Identificação',
                    children: [
                      _campoTipoProduto(),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _tituloController,
                        decoration: const InputDecoration(
                          labelText: "Título *",
                          helperText: "Nome claro e descritivo que identifique o trabalho no repositório.",
                          helperMaxLines: 2,
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? "Informe o título" : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _resumoController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: "Resumo",
                          helperText: "Uma ou duas frases. Aparece no card do catálogo.",
                          helperMaxLines: 2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  BlocoFormulario(
                    numero: 3,
                    titulo: 'Conteúdo',
                    children: [
                      TextFormField(
                        controller: _conteudoController,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          labelText: "Conteúdo *",
                          alignLabelWithHint: true,
                          helperText: "O que é o produto, como foi desenvolvido e quais os resultados.",
                          helperMaxLines: 2,
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? "Informe o conteúdo" : null,
                      ),
                      const SizedBox(height: 16),
                      // Instruções de uso (opcional, D5): aparecem destacadas no detalhe
                      TextFormField(
                        controller: _instrucoesController,
                        maxLines: 4,
                        maxLength: 5000,
                        decoration: const InputDecoration(
                          labelText: "Instruções de uso (opcional)",
                          hintText: "Como aplicar este material: público, tempo, materiais necessários, passo a passo.",
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _secaoArquivos(),
                  const SizedBox(height: 28),
                  _botoes(auth),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _secaoArquivos() {
    final vazio = _arquivosAtuais.isEmpty && _arquivosNovos.isEmpty;
    final faltaAutorizacao = _tentouSalvar && _arquivosNovos.isNotEmpty && !_autorizacaoDivulgacao;
    return BlocoFormulario(
      numero: 4,
      titulo: 'Arquivos',
      descricao: 'Opcional. Anexe o material produzido (apostila, jogo, apresentação, etc.).',
      children: [
          // Área clicável no lugar do botão "Anexar arquivo" (protótipo do Figma)
          AreaDeEnvio(
            onTap: _salvando ? null : _escolherArquivos,
            detalhe: 'PDF, imagens (PNG/JPG), DOCX, PPTX, XLSX ou ZIP — até ${Produto.tamanhoMaximoMb} MB cada.',
          ),
          const SizedBox(height: 8),
          if (vazio)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Nenhum arquivo anexado.', style: TextStyle(color: AppColors.textSecondary)),
            ),
          for (final p in _arquivosAtuais)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insert_drive_file_outlined),
              title: Text(p.nomeOriginal, overflow: TextOverflow.ellipsis),
              subtitle: Text(p.tamanhoFormatado),
              trailing: IconButton(
                tooltip: 'Remover',
                icon: Icon(Icons.delete_outline, color: Colors.red.shade700),
                onPressed: _salvando
                    ? null
                    : () => setState(() {
                          _arquivosAtuais.remove(p);
                          _arquivosRemovidos.add(p);
                        }),
              ),
            ),
          for (final n in _arquivosNovos)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.upload_file_outlined, color: AppColors.greenDark),
              title: Text(n.nome, overflow: TextOverflow.ellipsis),
              subtitle: Text('${Produto.formatarTamanho(n.bytes.length)} · será enviado ao salvar'),
              trailing: IconButton(
                tooltip: 'Remover',
                icon: Icon(Icons.close, color: Colors.red.shade700),
                onPressed: _salvando ? null : () => setState(() => _arquivosNovos.remove(n)),
              ),
            ),
          if (_arquivosRemovidos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _arquivosRemovidos.length == 1
                    ? '1 arquivo será removido ao salvar.'
                    : '${_arquivosRemovidos.length} arquivos serão removidos ao salvar.',
                style: TextStyle(fontSize: AppFonte.legenda, color: Colors.red.shade700),
              ),
            ),
          // RN-08: autorização de divulgação para os arquivos novos
          if (_arquivosNovos.isNotEmpty) ...[
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _autorizacaoDivulgacao,
              onChanged: _salvando ? null : (v) => setState(() => _autorizacaoDivulgacao = v ?? false),
              title: const Text(
                'Declaro que tenho autorização para divulgar estes arquivos no repositório.',
                style: TextStyle(fontSize: AppFonte.secundario),
              ),
              subtitle: faltaAutorizacao
                  ? Text('Obrigatório para enviar os arquivos (RN-08).',
                      style: TextStyle(fontSize: AppFonte.legenda, color: Colors.red.shade700))
                  : null,
            ),
          ],
      ],
    );
  }

  Widget _botoes(AuthProvider auth) {
    const carregando = SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
    );
    if (!_podeEnviar(auth)) {
      // Professor/admin editando a publicação de outra pessoa: só salvar
      return SizedBox(
        height: 48,
        child: ElevatedButton.icon(
          onPressed: _salvando ? null : _salvar,
          icon: _salvando ? carregando : const Icon(Icons.save_outlined),
          label: const Text('Salvar alterações'),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Salvar rascunho'),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _salvando ? null : _enviar,
              icon: _salvando ? carregando : const Icon(Icons.send_outlined),
              label: const Text('Enviar para avaliação'),
            ),
          ),
        ),
      ],
    );
  }

  /// Tipo de produto (RN-14): obrigatório, com a definição do FORPROEX abaixo da escolha.
  Widget _campoTipoProduto() {
    TipoProduto? escolhido;
    for (final t in _tiposProduto) {
      if (t.codigo == _tipoProduto) escolhido = t;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_tipoPendente && _tipoProduto == null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.submetido.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.submetido.withValues(alpha: 0.4)),
            ),
            child: const Text(
              'Esta publicação foi criada antes da classificação por tipo de produto. '
              'Escolha o tipo de produto para salvar.',
              style: TextStyle(fontSize: AppFonte.secundario, color: AppColors.submetidoTexto),
            ),
          ),
          const SizedBox(height: 12),
        ],
        DropdownButtonFormField<String>(
          // Só usa o valor quando a lista já carregou (evita erro do Dropdown)
          value: _tiposProduto.any((t) => t.codigo == _tipoProduto) ? _tipoProduto : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Tipo de produto *'),
          items: [
            for (final t in _tiposProduto)
              DropdownMenuItem<String>(value: t.codigo, child: Text(t.nome, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: _salvando ? null : (v) => setState(() => _tipoProduto = v),
          validator: (v) => v == null ? 'Escolha o tipo de produto' : null,
        ),
        if (escolhido != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              escolhido.definicao,
              style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
            ),
          ),
      ],
    );
  }

  /// "Encontre o projeto": filtros + lista de projetos + projeto escolhido.
  Widget _blocoProjeto() {
    final semProjeto = _tentouSalvar && _projetoSelecionado == null;
    return BlocoFormulario(
      numero: 1,
      titulo: 'Vínculo ao projeto *',
      descricao: 'Toda publicação pertence a um projeto. O tipo e a área do conhecimento vêm do projeto escolhido.',
      comErro: semProjeto,
      children: [
          if (_projetoSelecionado != null)
            _projetoEscolhido(_projetoSelecionado!)
          else ...[
            _filtros(),
            const SizedBox(height: 12),
            _listaProjetos(),
          ],
          if (semProjeto)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Escolha o projeto da publicação.',
                  style: TextStyle(fontSize: AppFonte.legenda, color: Colors.red.shade700)),
            ),
      ],
    );
  }

  Widget _filtros() {
    final grandesAreas = _opcoesArea(0);
    final areas = _grandeAreaFiltro == null ? const <AreaConhecimento>[] : _opcoesArea(1);
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 250,
          child: TextField(
            controller: _buscaProjetoController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              isDense: true,
              labelText: 'Buscar projeto',
              hintText: 'Nome, descrição ou área',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
          ),
        ),
        SizedBox(
          width: 170,
          child: DropdownButtonFormField<int?>(
            value: _tipoFiltro,
            isExpanded: true,
            decoration: const InputDecoration(isDense: true, labelText: 'Tipo'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Todos')),
              for (final t in _tipos) DropdownMenuItem<int?>(value: t.id, child: Text(t.nome)),
            ],
            onChanged: (v) => setState(() {
              _tipoFiltro = v;
              // As áreas disponíveis dependem do tipo: recomeça a cascata
              _grandeAreaFiltro = null;
              _areaFiltro = null;
            }),
          ),
        ),
        SizedBox(
          width: 250,
          child: DropdownButtonFormField<String?>(
            key: ValueKey('grande-$_tipoFiltro'),
            value: grandesAreas.any((a) => a.codigo == _grandeAreaFiltro) ? _grandeAreaFiltro : null,
            isExpanded: true,
            decoration: const InputDecoration(isDense: true, labelText: 'Grande área'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Todas')),
              for (final a in grandesAreas)
                DropdownMenuItem<String?>(value: a.codigo, child: Text(a.nome, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() {
              _grandeAreaFiltro = v;
              _areaFiltro = null;
            }),
          ),
        ),
        if (_grandeAreaFiltro != null)
          SizedBox(
            width: 250,
            child: DropdownButtonFormField<String?>(
              key: ValueKey('area-$_grandeAreaFiltro'),
              value: areas.any((a) => a.codigo == _areaFiltro) ? _areaFiltro : null,
              isExpanded: true,
              decoration: const InputDecoration(isDense: true, labelText: 'Área'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Todas')),
                for (final a in areas)
                  DropdownMenuItem<String?>(value: a.codigo, child: Text(a.nome, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _areaFiltro = v),
            ),
          ),
        if (_temFiltro)
          TextButton.icon(
            onPressed: _limparFiltros,
            icon: const Icon(Icons.filter_alt_off, size: 18),
            label: const Text('Limpar filtros'),
          ),
      ],
    );
  }

  Widget _listaProjetos() {
    if (_carregandoProjetos) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(color: AppColors.greenPrimary)),
      );
    }
    if (_erroCarga != null) {
      return Column(
        children: [
          Text(_erroCarga!, style: TextStyle(color: Colors.red.shade700)),
          TextButton(onPressed: _carregarAuxiliares, child: const Text('Tentar novamente')),
        ],
      );
    }
    if (_projetosDisponiveis.isEmpty) {
      return const Text(
        'Nenhum projeto disponível. Os projetos precisam estar classificados e em andamento; '
        'fale com o professor responsável.',
        style: TextStyle(color: AppColors.textSecondary),
      );
    }

    final lista = _projetosFiltrados;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          lista.length == 1 ? '1 projeto encontrado' : '${lista.length} projetos encontrados',
          style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        if (lista.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Nenhum projeto com esses filtros.', style: TextStyle(color: AppColors.textSecondary)),
          )
        else
          ConstrainedBox(
            // Lista com rolagem própria para não empurrar o resto do formulário
            constraints: const BoxConstraints(maxHeight: 300),
            child: Material(
              color: Colors.transparent,
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: lista.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
                itemBuilder: (context, i) {
                  final p = lista[i];
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.folder_outlined, color: AppColors.greenDark),
                    title: Text(p.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${p.categoriaNome ?? ''} · ${p.areaTexto}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Text('Escolher', style: TextStyle(color: AppColors.greenDark)),
                    onTap: () => setState(() => _projetoSelecionado = p),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _projetoEscolhido(Projeto p) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.greenLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline, color: AppColors.greenDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                if (p.categoriaNome != null)
                  Text('Tipo: ${p.categoriaNome}', style: const TextStyle(fontSize: AppFonte.legenda)),
                Text(
                  'Área: ${p.areaTexto}',
                  style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _salvando ? null : () => setState(() => _projetoSelecionado = null),
            child: const Text('Trocar'),
          ),
        ],
      ),
    );
  }
}
