import 'package:flutter/material.dart';

class ArchitectInterfacePage extends StatelessWidget {
  const ArchitectInterfacePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Text(
            'Architect interface\n(to be designed)',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
