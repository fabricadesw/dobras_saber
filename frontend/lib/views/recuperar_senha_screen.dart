import 'package:flutter/material.dart';
import '../core/api_resposta.dart';
import '../core/app_colors.dart';
import '../services/auth_service.dart';
import '../core/app_fonte.dart';

/// Recuperação de senha (RF-GER-01) em dois passos:
/// 1. o usuário informa o e-mail e pede o código;
/// 2. informa o código, a nova senha e a confirmação.
///
/// MODO DE DESENVOLVIMENTO (decisão D2-a): o código é exibido no terminal do servidor
/// (válido por 30 minutos, uso único); o envio por e-mail é trabalho futuro.
/// Ao concluir, a tela fecha devolvendo o e-mail para o login.
class RecuperarSenhaScreen extends StatefulWidget {
  final String emailInicial;

  const RecuperarSenhaScreen({super.key, this.emailInicial = ''});

  @override
  State<RecuperarSenhaScreen> createState() => _RecuperarSenhaScreenState();
}

class _RecuperarSenhaScreenState extends State<RecuperarSenhaScreen> {
  final _service = AuthService();
  final _formEmail = GlobalKey<FormState>();
  final _formSenha = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _codigo = TextEditingController();
  final _novaSenha = TextEditingController();
  final _confirmacao = TextEditingController();

  bool _codigoSolicitado = false; // passo 2
  bool _enviando = false;
  bool _ocultarSenha = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.emailInicial);
  }

  @override
  void dispose() {
    _email.dispose();
    _codigo.dispose();
    _novaSenha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  String _semPrefixo(Object e) => mensagemDeErro(e);

  Future<void> _solicitarCodigo() async {
    if (!_formEmail.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await _service.solicitarCodigo(_email.text.trim());
      if (!mounted) return;
      setState(() => _codigoSolicitado = true);
    } catch (e) {
      if (mounted) setState(() => _erro = _semPrefixo(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _redefinir() async {
    if (!_formSenha.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await _service.redefinirSenha(_email.text.trim(), _codigo.text.trim(), _novaSenha.text);
      if (!mounted) return;
      Navigator.of(context).pop(_email.text.trim()); // volta ao login com o e-mail
    } catch (e) {
      if (mounted) setState(() => _erro = _semPrefixo(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  InputDecoration _decoracao(String rotulo, {String? dica, Widget? sufixo}) => InputDecoration(
        labelText: rotulo,
        hintText: dica,
        suffixIcon: sufixo,
      );

  Widget _botaoPrincipal(String texto, VoidCallback acao) => SizedBox(
        height: 46,
        child: ElevatedButton(
          onPressed: _enviando ? null : acao,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.greenDark,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: _enviando
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(texto, style: const TextStyle(fontSize: AppFonte.corpo, fontWeight: FontWeight.bold)),
        ),
      );

  Widget _passoEmail() {
    return Form(
      key: _formEmail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Informe o e-mail da sua conta. Vamos gerar um código para você criar uma nova senha.',
            style: TextStyle(fontSize: AppFonte.secundario, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofocus: _email.text.isEmpty,
            decoration: _decoracao('E-mail', dica: 'Digite seu e-mail'),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return 'Informe o seu e-mail';
              if (!t.contains('@') || !t.contains('.')) return 'Informe um e-mail válido';
              return null;
            },
            onFieldSubmitted: (_) => _solicitarCodigo(),
          ),
          const SizedBox(height: 20),
          _botaoPrincipal('Enviar código', _solicitarCodigo),
        ],
      ),
    );
  }

  Widget _passoSenha() {
    final mostrarSenha = IconButton(
      tooltip: _ocultarSenha ? 'Mostrar senha' : 'Ocultar senha',
      icon: Icon(
        _ocultarSenha ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        size: 20,
        color: AppColors.textSecondary,
      ),
      onPressed: () => setState(() => _ocultarSenha = !_ocultarSenha),
    );
    return Form(
      key: _formSenha,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.greenLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Se o e-mail ${_email.text.trim()} estiver cadastrado, um código de recuperação foi gerado. '
              'Ele vale por 30 minutos e só pode ser usado uma vez.\n\n'
              'Nesta versão, o código é entregue pela administração do sistema; '
              'o envio por e-mail está previsto para uma próxima versão.',
              style: const TextStyle(fontSize: AppFonte.secundario, color: AppColors.textPrimary, height: 1.35),
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _codigo,
            autofocus: true,
            decoration: _decoracao('Código de recuperação'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o código recebido' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _novaSenha,
            obscureText: _ocultarSenha,
            decoration: _decoracao('Nova senha', dica: 'Mínimo de 6 caracteres', sufixo: mostrarSenha),
            validator: (v) => (v ?? '').length < 6 ? 'A senha precisa ter pelo menos 6 caracteres' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmacao,
            obscureText: _ocultarSenha,
            decoration: _decoracao('Confirme a nova senha'),
            validator: (v) => v != _novaSenha.text ? 'As senhas não conferem' : null,
            onFieldSubmitted: (_) => _redefinir(),
          ),
          const SizedBox(height: 20),
          _botaoPrincipal('Redefinir senha', _redefinir),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _enviando
                ? null
                : () => setState(() {
                      _codigoSolicitado = false;
                      _erro = null;
                      _codigo.clear();
                    }),
            style: TextButton.styleFrom(foregroundColor: AppColors.greenDark),
            child: const Text('Não recebi o código / pedir outro'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.greenDark,
        title: const Text('Recuperar senha'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _codigoSolicitado ? 'Passo 2 de 2 — Nova senha' : 'Passo 1 de 2 — Seu e-mail',
                  style: const TextStyle(fontSize: AppFonte.corpo, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                if (_codigoSolicitado) _passoSenha() else _passoEmail(),
                if (_erro != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _erro!,
                    style: TextStyle(color: Colors.red.shade700, fontSize: AppFonte.secundario),
                    semanticsLabel: 'Erro: ${_erro!}',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
