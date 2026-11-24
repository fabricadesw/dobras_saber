import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/app_fonte.dart';

class StatusChip extends StatelessWidget {
  final String status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getStatusColor(status);
    final label = AppColors.getStatusLabel(status);
    // Texto em tom escuro para contraste WCAG (RNF-05); a cor viva fica no fundo e na bolinha
    final corTexto = AppColors.getStatusTextColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: corTexto,
              fontWeight: FontWeight.w600,
              fontSize: AppFonte.legenda,
            ),
          ),
        ],
      ),
    );
  }
}