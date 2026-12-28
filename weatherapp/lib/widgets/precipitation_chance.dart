import 'package:flutter/material.dart';

class PrecipitationChance extends StatelessWidget {
  const PrecipitationChance(this.probability, {super.key});

  final int? probability;

  @override
  Widget build(BuildContext context) {
    final label = probability == null ? '정보 없음' : '$probability%';
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.water_drop_outlined,
            size: 14,
            color: Color(0xFF1A73E8),
          ),
          const SizedBox(width: 2),
          Text(
            label,
            semanticsLabel: '강수 확률 $label',
            style: const TextStyle(
              color: Color(0xFF1A73E8),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
