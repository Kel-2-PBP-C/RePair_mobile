import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/menu.dart';
import 'package:repair_mobile/shared/navi.dart';
import 'package:repair_mobile/profile-post/post_page.dart';
import 'package:repair_mobile/barter/barter_page.dart';

class ItemCard extends StatelessWidget {
  final ItemHomepage item;

  const ItemCard(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.secondary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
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
              MaterialPageRoute(
                builder: (context) => const PostPage(),
              ),
            );
          }

          if (item.name == "Detail Barter") {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BarterDetails(),
              ),
            );
          }

          if (item.name == "Keranjang") {
            // Navigasi modul Keranjang.
          }

          if (item.name == "Profile") {
            // Navigasi modul Profile.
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