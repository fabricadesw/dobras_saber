import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_resposta.dart';
import '../core/app_colors.dart';
import '../providers/auth_provider.dart';
import 'home_screen.dart';
import '../core/app_fonte.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  // Cadastro público: estudante (ativo na hora) ou professor (aguarda aprovação do admin)
  String _perfilSelecionado = 'estudante';
  bool _obscureSenha = true;
  bool _obscureConfirmarSenha = true;

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  // Guardado para poder esconder o aviso de sucesso ao sair desta tela
  ScaffoldMessengerState? _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void deactivate() {
    // O aviso de sucesso dura 10 s; sem isto ele continuaria aparecendo
    // no rodapé das próximas telas (login, painel...).
    _messenger?.hideCurrentSnackBar();
    super.deactivate();
  }

  void _fazerCadastro() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      final dadosCadastro = {
        'nome': _nomeController.text.trim(),
        'email': _emailController.text.trim(),
        'senha': _senhaController.text.trim(),
        'perfil': _perfilSelecionado,
      };

      try {
        final sucesso = await authProvider.cadastrar(dadosCadastro);

        if (!mounted) return;
        if (!sucesso) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(authProvider.erro ?? 'Não foi possível realizar o cadastro.'),
              backgroundColor: AppColors.redAccent,
            ),
          );
          return;
        }

        final ehProfessor = _perfilSelecionado == 'professor';
          // Exibe a SnackBar sem voltar automaticamente, adicionando o botão para ir à Home
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ehProfessor
                  ? 'Cadastro enviado! Você poderá entrar assim que a administração aprovar sua conta de professor.'
                  : 'Cadastro realizado com sucesso! Você já pode entrar.'),
              backgroundColor: AppColors.greenDark,
              duration: const Duration(seconds: 10), // Mantém a barra visível por mais tempo
              action: SnackBarAction(
                label: 'Ir para o catálogo',
                textColor: Colors.white,
                onPressed: () {
                  // Navega diretamente para a HomeScreen limpando a pilha de telas
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const HomeScreen()),
                    (route) => false,
                  );
                },
              ),
            ),
          );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(mensagemDeErro(e)),
              backgroundColor: AppColors.redAccent,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Criar conta',
          style: TextStyle(fontSize: AppFonte.tituloSecao, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.greenDark,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 32.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(16, 24, 40, 0.08),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(28.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- TÍTULO ---
                    const Text(
                      'Cadastro de usuário',
                      style: TextStyle(
                        fontSize: AppFonte.tituloPagina,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Preencha os seus dados para solicitar o acesso ao repositório.',
                      style: TextStyle(
                        fontSize: AppFonte.secundario,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- CAMPO NOME COMPLETO ---
                    const Text(
                      'Nome completo',
                      style: TextStyle(
                        fontSize: AppFonte.secundario,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nomeController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: 'Digite seu nome completo',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Informe seu nome completo';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // --- CAMPO E-MAIL ---
                    const Text(
                      'E-mail Institucional',
                      style: TextStyle(
                        fontSize: AppFonte.secundario,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        hintText: 'exemplo@osorio.ifrs.edu.br',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Informe o e-mail';
                        }
                        if (!value.contains('@')) {
                          return 'Informe um e-mail válido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // --- PERFIL: estudante ou professor (professor aguarda aprovação) ---
                    const Text(
                      'Eu sou',
                      style: TextStyle(
                        fontSize: AppFonte.secundario,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'estudante',
                          label: Text('Estudante'),
                          icon: Icon(Icons.school_outlined),
                        ),
                        ButtonSegment(
                          value: 'professor',
                          label: Text('Professor'),
                          icon: Icon(Icons.co_present_outlined),
                        ),
                      ],
                      selected: {_perfilSelecionado},
                      showSelectedIcon: false,
                      onSelectionChanged: (sel) => setState(() => _perfilSelecionado = sel.first),
                    ),
                    if (_perfilSelecionado == 'professor') ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7E6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, size: 18, color: Color(0xFFB45309)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Contas de professor passam pela aprovação da administração antes do primeiro acesso.',
                                style: TextStyle(fontSize: AppFonte.legenda, color: Color(0xFFB45309)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // --- CAMPO SENHA ---
                    const Text(
                      'Senha',
                      style: TextStyle(
                        fontSize: AppFonte.secundario,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _senhaController,
                      textInputAction: TextInputAction.next,
                      obscureText: _obscureSenha,
                      decoration: InputDecoration(
                        hintText: 'Crie uma senha',
                        suffixIcon: IconButton(
                          tooltip: _obscureSenha ? 'Mostrar senha' : 'Ocultar senha',
                          icon: Icon(
                            _obscureSenha
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureSenha = !_obscureSenha;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Informe uma senha';
                        }
                        if (value.length < 6) {
                          return 'A senha deve ter no mínimo 6 caracteres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // --- CAMPO CONFIRMAR SENHA ---
                    const Text(
                      'Confirmar senha',
                      style: TextStyle(
                        fontSize: AppFonte.secundario,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _confirmarSenhaController,
                      obscureText: _obscureConfirmarSenha,
                      // Enter no último campo envia o cadastro (heurística H7)
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!Provider.of<AuthProvider>(context, listen: false).carregando) {
                          _fazerCadastro();
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Repita a senha',
                        suffixIcon: IconButton(
                          tooltip: _obscureConfirmarSenha ? 'Mostrar senha' : 'Ocultar senha',
                          icon: Icon(
                            _obscureConfirmarSenha
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmarSenha = !_obscureConfirmarSenha;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value != _senhaController.text) {
                          return 'As senhas não coincidem';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 28),

                    // --- BOTÃO CADASTRAR ---
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: authProvider.carregando ? null : _fazerCadastro,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.greenDark,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: authProvider.carregando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Finalizar cadastro',
                                style: TextStyle(
                                  fontSize: AppFonte.corpo,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- LINK PARA VOLTAR AO LOGIN ---
                    // Wrap: em tela estreita "Entre" desce para a linha de baixo (RNF-02)
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Já possui uma conta? ',
                          style: TextStyle(
                            fontSize: AppFonte.secundario,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: const Text(
                            'Entre',
                            style: TextStyle(
                              fontSize: AppFonte.secundario,
                              fontWeight: FontWeight.bold,
                              color: AppColors.greenDark,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}