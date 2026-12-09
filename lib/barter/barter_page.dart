import 'package:flutter/material.dart';

class BarterPage extends StatelessWidget {
  const BarterPage({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showAppBar ? AppBar(title: const Text('Barter Barang')) : null,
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