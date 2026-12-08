import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/shared/navi.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
import 'package:repair_mobile/screens/cart_page.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_screen.dart';
import 'package:repair_mobile/barter_details/screens/barter_details_page.dart';

class ItemCard extends StatelessWidget {
  final ItemHomepage item;

  const ItemCard(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      // Menggunakan warna sekunder dari skema tema aplikasi.
      color: Theme.of(context).colorScheme.secondary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        // Aksi ketika kartu ditekan oleh pengguna.
        onTap: () {
          // Menampilkan SnackBar dengan pesan interaktif.
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text("Kamu telah menekan tombol ${item.name}!"),
              ),
            );

          if (item.name == "Posts") {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PostPage()),
            );
          }
          
          //TODO: ONLY FOR TESTING PURPOSES
          if (item.name == "Detail Barter") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const BarterDetailsPage(
                  barterId: 'd27a9fa0-3ba0-4a7b-b074-e3c2f166bc62',
                ),
              ),
            );
          }

          //Nanti di production ganti yang ini
          /*
          if (item.name == "Detail Barter") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BarterDetailsPage(barterId: barang.id),
              ),
            );
          }
          */
          
          if (item.name == "Keranjang") {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CartPage()),
            );
          }
          if (item.name == "Profile") {
            //Navigator.push(context,
            //MaterialPageRoute(builder: (context) => const <ISI INI SESUAI NAMA WIDGET>));
            // Kalau udah ganti bagian <ISI INI SESUAI NAMA WIDGET>, ilangin komennya
          }
          if (item.name == "Barter") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const BarterPage(),
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon, color: Colors.white, size: 30.0),
                const Padding(padding: EdgeInsets.all(3)),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
