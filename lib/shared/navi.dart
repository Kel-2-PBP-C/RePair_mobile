import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/item_card.dart';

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
      body: Center(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 16.0),
              child: Text(
                'Selamat datang di MyPortfolio Mobile!',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18.0),
              ),
            ),

            // GridView menampilkan kartu tombol dalam tata letak kisi 3 kolom.
            GridView.count(
              primary: true,
              padding: const EdgeInsets.all(20),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              crossAxisCount: 3,
              // shrinkWrap agar ukuran kisi menyesuaikan tinggi konten anak.
              shrinkWrap: true,
              children: items.map((ItemHomepage item) {
                return ItemCard(item);
              }).toList(),
            ),
          ],
        ),
      ),
      // body: const Center(child: Text('Ini laman miliki Dzaki!')),
    );
  }
}
