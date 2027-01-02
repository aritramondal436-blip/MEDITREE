import 'package:flutter/material.dart';

import '../core/app_models.dart';
import '../core/app_theme.dart';

class BenefitsStrip extends StatelessWidget {
  const BenefitsStrip({
    super.key,
    required this.benefits,
    this.backgroundColor = Colors.white,
    this.borderColor = AppColors.border,
  });

  final List<Benefit> benefits;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < benefits.length; i++) ...[
            Expanded(
              child: _BenefitItem(benefit: benefits[i]),
            ),
            if (i != benefits.length - 1)
              Container(
                width: 1,
                height: 56,
                margin: const EdgeInsets.only(top: 6),
                color: const Color(0xFFE7EFEC),
              ),
          ],
        ],
      ),
    );
  }
}

class _BenefitItem extends StatelessWidget {
  const _BenefitItem({required this.benefit});
  final Benefit benefit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: benefit.color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(benefit.icon, color: benefit.color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            benefit.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.2,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}
