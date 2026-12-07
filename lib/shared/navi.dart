import 'package:flutter/material.dart';
import 'package:repair_mobile/shared/item_card.dart';
import 'package:repair_mobile/barter/barter_page.dart';

class ItemHomepage {
  final String name;
  final IconData icon;

  ItemHomepage(this.name, this.icon);
}

final List<ItemHomepage> items = [
  ItemHomepage("Detail barter", Icons.folder),
  ItemHomepage("Posts", Icons.folder),
  ItemHomepage("Keranjang", Icons.folder),
  ItemHomepage("Barter", Icons.folder),
  ItemHomepage("Profile", Icons.folder),
];

class Nav extends StatelessWidget {
  const Nav({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile Post')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'Selamat datang di MyPortfolio Mobile!',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            GridView.count(
              padding: const EdgeInsets.all(20),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: items.map((ItemHomepage item) {
                if (item.name == 'Barter') {
                  return Card(
                    color: Theme.of(context).colorScheme.secondary,
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BarterPage(),
                          ),
                        );
                      },
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.folder, color: Colors.white),
                          SizedBox(height: 8),
                          Text(
                            'Barter',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ItemCard(item);
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}