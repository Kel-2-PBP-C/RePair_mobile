import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter_details/menu.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Repair.',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          secondary: Colors.amber[700],
        ),
        useMaterial3: true,
      ),
      home: BarterDetails(),
    );
  }
}
