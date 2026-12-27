import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/database_helper.dart';
import 'data/product_dao.dart';
import 'providers/product_provider.dart';
import 'screens/main_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(BarcodeStoreApp(productDao: ProductDao(DatabaseHelper())));
}

class BarcodeStoreApp extends StatelessWidget {
  const BarcodeStoreApp({super.key, required this.productDao});

  final ProductDao productDao;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProductProvider(productDao)..loadProducts(),
      child: MaterialApp(
        title: 'Barcode Store',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          inputDecorationTheme: const InputDecorationThemeData(
            border: OutlineInputBorder(),
          ),
          snackBarTheme: const SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
          ),
        ),
        home: const MainScreen(),
      ),
    );
  }
}
