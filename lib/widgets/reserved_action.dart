import 'package:flutter/material.dart';

/// Écran affiché à la place d'une action que le rôle courant ne peut pas
/// faire, ou qui n'est plus possible pour l'échantillon. Les listes ne
/// proposent déjà pas ces actions : cet écran couvre les autres accès.
class ReservedActionScreen extends StatelessWidget {
  final String title;
  final String message;

  const ReservedActionScreen({
    super.key,
    required this.title,
    required this.message,
  });

  static const labOnly =
      'Action réservée au laboratoire (biologiste ou administrateur).';
  static const conveyorOnly =
      'Action réservée au convoyeur (ou à l’administrateur).';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 48,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Retour'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
