import 'package:flutter/material.dart';
import 'package:lstracker/data/models/sync_refusal.dart';

/// Encadré d'un échantillon refusé par le serveur : ce qu'il faut faire
/// selon le code, le message du serveur, et le bouton « Renvoyer ».
class SyncRefusalBanner extends StatelessWidget {
  final String? code;
  final String? message;
  final VoidCallback? onResend;

  const SyncRefusalBanner({
    super.key,
    required this.code,
    required this.message,
    this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    final red = Colors.red.shade800;
    final msg = (message ?? '').trim();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.block, color: red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Refusé par le serveur',
                  style: TextStyle(fontWeight: FontWeight.bold, color: red),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(SyncRefusal.explain(code), style: TextStyle(color: red)),
          if (msg.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              msg,
              style: TextStyle(color: red, fontStyle: FontStyle.italic),
            ),
          ],
          if (onResend != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onResend,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text('Renvoyer'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
