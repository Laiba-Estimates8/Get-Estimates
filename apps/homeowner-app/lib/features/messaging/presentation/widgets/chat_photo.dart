import 'dart:convert';
import 'package:flutter/material.dart';

class ChatPhoto extends StatelessWidget {
  const ChatPhoto({super.key, required this.encoded});
  final String encoded;
  @override
  Widget build(BuildContext context) {
    try {
      final bytes = base64Decode(encoded);
      return GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            child: Stack(
              children: [
                InteractiveViewer(
                  maxScale: 5,
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    tooltip: 'Close photo',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
        ),
        child: Image.memory(
          bytes,
          width: 220,
          height: 180,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Text('Photo unavailable'),
        ),
      );
    } catch (_) {
      return const Text('Photo unavailable');
    }
  }
}
