import 'package:flutter/material.dart';

class BarterPage extends StatelessWidget {
  const BarterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Barter Barang'),
      ),
      body: const Center(
        child: Text(
          'Halaman Barter Aisha',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}