import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../providers/auth_provider.dart';
import 'home_screen.dart';
import 'cadastro_screen.dart';
import 'recuperar_senha_screen.dart';
import '../core/app_fonte.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  bool _obscureSenha = true;

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  void _fazerLogin() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final sucesso = await authProvider.login(
        _emailController.text.trim(),
        _senhaController.text.trim(),
      );

      if (!mounted) return;
      if (sucesso) {
        _voltarParaHome();
        return;
      }
      // Mostra a mensagem da API (ex.: senha incorreta, usuário inativo)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.erro ?? 'E-mail ou senha inválidos.'),
          backgroundColor: AppColors.redAccent,
        ),
      );
    }
  }

  /// Volta para o catálogo: fecha esta tela se ela foi aberta pela home,
  /// ou abre a home caso o login seja a primeira tela da pilha.
  void _voltarParaHome() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(true);
    } else {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  void _acessarSemLogin() => _voltarParaHome();

  void _irParaCadastro() {
    // Redireciona o utilizador para o ecrã de cadastro/registo
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CadastroScreen()),
    );
  }

  /// "Esqueci minha senha" (RF-GER-01). Ao voltar com sucesso, avisa e já preenche o e-mail.
  Future<void> _irParaRecuperacao() async {
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => RecuperarSenhaScreen(emailInicial: _emailController.text.trim())),
    );
    if (email == null || !mounted) return;
    _emailController.text = email;
    _senhaController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Senha redefinida. Entre com a nova senha.'),
        backgroundColor: AppColors.greenDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- CARD PRINCIPAL ---
              Container(
                constraints: const BoxConstraints(maxWidth: 440),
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
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- CABEÇALHO VERDE INSTITUCIONAL ---
                    Container(
                      color: AppColors.greenDark,
                      padding: const EdgeInsets.symmetric(vertical: 28.0, horizontal: 24.0),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Image.asset(
                              'assets/logo.png',
                              semanticLabel: 'Logotipo Dobras do Saber',
                              height: 52,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'REPOSITÓRIO INSTITUCIONAL DOS PROJETOS DE\nENSINO, PESQUISA E EXTENSÃO.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: AppFonte.legenda,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE0E0E0),
                              letterSpacing: 0.5,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Dobras do Saber',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: AppFonte.tituloPagina,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // --- FORMULÁRIO ---
                    Padding(
                      padding: const EdgeInsets.all(28.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Acesse com suas credenciais institucionais.',
                              style: TextStyle(
                                fontSize: AppFonte.secundario,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // --- CAMPO E-MAIL ---
                            const Text(
                              'E-mail',
                              style: TextStyle(
                                fontSize: AppFonte.secundario,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              // Enter no e-mail vai para a senha (heurística H7)
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                hintText: 'Digite seu e-mail',
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Informe o seu e-mail';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),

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
                              obscureText: _obscureSenha,
                              // Enter na senha entra (heurística H7)
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) {
                                if (!Provider.of<AuthProvider>(context, listen: false).carregando) {
                                  _fazerLogin();
                                }
                              },
                              decoration: InputDecoration(
                                hintText: 'Digite sua senha',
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
                                  return 'Informe a sua senha';
                                }
                                return null;
                              },
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _irParaRecuperacao,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.greenDark,
                                  textStyle: const TextStyle(fontSize: AppFonte.secundario, fontWeight: FontWeight.w600),
                                ),
                                child: const Text('Esqueci minha senha'),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // --- BOTÃO ENTRAR ---
                            SizedBox(
                              height: 46,
                              child: ElevatedButton(
                                onPressed: authProvider.carregando ? null : _fazerLogin,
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
                                        'Entrar',
                                        style: TextStyle(
                                          fontSize: AppFonte.corpo,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            // --- LIGAÇÃO / LINK DE CADASTRO ---
                            // Wrap em vez de Row: em telas estreitas o link desce para a linha de baixo
                            // em vez de estourar a largura (RNF-02)
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  'Ainda não tem conta? ',
                                  style: TextStyle(
                                    fontSize: AppFonte.secundario,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                InkWell(
                                  onTap: _irParaCadastro,
                                  borderRadius: BorderRadius.circular(4),
                                  child: const Text(
                                    'Cadastre-se',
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

                            const SizedBox(height: 20),
                            const Divider(color: AppColors.border, height: 1),
                            const SizedBox(height: 20),

                            // --- BOTÃO ACESSAR SEM LOGIN ---
                            SizedBox(
                              height: 46,
                              child: OutlinedButton.icon(
                                onPressed: _acessarSemLogin,
                                icon: const Icon(
                                  Icons.home_outlined,
                                  size: 18,
                                  color: AppColors.greenDark,
                                ),
                                label: const Text(
                                  'Acessar o repositório sem login',
                                  style: TextStyle(
                                    fontSize: AppFonte.corpo,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.greenDark,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppColors.border),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // --- RODAPÉ INSTITUCIONAL ---
              const Text(
                'Instituto Federal de Educação, Ciência e Tecnologia do Rio Grande do Sul\n© 2026 — Todos os direitos reservados',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppFonte.legenda,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}