import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_fonte.dart';

/// Card numerado de um formulário dividido em etapas (D4; referência: protótipo do Figma).
/// Ajuda a reconhecer onde se está e o que falta (heurísticas H6 e H8).
class BlocoFormulario extends StatelessWidget {
  final int numero;
  final String titulo;
  final String? descricao;

  /// Destaca a borda em vermelho (ex.: campo obrigatório do bloco não preenchido).
  final bool comErro;
  final List<Widget> children;

  const BlocoFormulario({
    super.key,
    required this.numero,
    required this.titulo,
    this.descricao,
    this.comErro = false,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: comErro ? Colors.red.shade700 : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabeçalho lido como título pelos leitores de tela
          Semantics(
            header: true,
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.greenLight, shape: BoxShape.circle),
                    child: Text(
                      '$numero',
                      style: const TextStyle(
                        fontSize: AppFonte.secundario,
                        fontWeight: FontWeight.bold,
                        color: AppColors.greenDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    titulo,
                    semanticsLabel: 'Etapa $numero: $titulo',
                    style: const TextStyle(
                      fontSize: AppFonte.corpo,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (descricao != null) ...[
            const SizedBox(height: 6),
            Text(
              descricao!,
              style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

/// Área clicável com borda tracejada para escolher arquivos (sem arrastar e soltar).
/// Para o leitor de tela é um botão chamado [rotulo].
class AreaDeEnvio extends StatelessWidget {
  final VoidCallback? onTap;
  final String rotulo;
  final String detalhe;

  const AreaDeEnvio({
    super.key,
    required this.onTap,
    required this.detalhe,
    this.rotulo = 'Anexar arquivos',
  });

  @override
  Widget build(BuildContext context) {
    final habilitado = onTap != null;
    return Semantics(
      button: true,
      enabled: habilitado,
      label: '$rotulo. $detalhe',
      excludeSemantics: true,
      child: CustomPaint(
        // Por cima do fundo, para a borda tracejada continuar visível
        foregroundPainter: _BordaTracejada(cor: habilitado ? AppColors.campoBorda : AppColors.border),
        child: Material(
          color: AppColors.greenLight.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.greenLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.upload_file_outlined, color: AppColors.greenDark),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Clique para selecionar os arquivos',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppFonte.secundario,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detalhe,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: AppFonte.legenda, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Desenha um retângulo arredondado com borda tracejada.
class _BordaTracejada extends CustomPainter {
  final Color cor;
  const _BordaTracejada({required this.cor});

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final caminho = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)));
    const traco = 6.0, espaco = 4.0;
    for (final metrica in caminho.computeMetrics()) {
      var distancia = 0.0;
      while (distancia < metrica.length) {
        canvas.drawPath(metrica.extractPath(distancia, distancia + traco), pincel);
        distancia += traco + espaco;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BordaTracejada antigo) => antigo.cor != cor;
}
