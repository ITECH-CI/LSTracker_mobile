import 'package:flutter/material.dart';

/// Avertissement non bloquant affiché sous un champ ; rien si [message]
/// est nul.
class InlineWarning extends StatelessWidget {
  final String? message;

  const InlineWarning(this.message, {super.key});

  static const color = Color(0xFFB45309);

  @override
  Widget build(BuildContext context) {
    final m = message;
    if (m == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              m,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
