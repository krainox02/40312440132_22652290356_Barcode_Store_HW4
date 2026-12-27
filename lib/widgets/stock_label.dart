import 'package:material_ui/material_ui.dart';

/// Shows the stock amount. [stock] is null when it was not entered.
class StockLabel extends StatelessWidget {
  const StockLabel({super.key, required this.stock});

  final int? stock;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return switch (stock) {
      null => Text(
        'Not specified',
        style: TextStyle(color: colors.onSurfaceVariant),
      ),
      0 => Text(
        'Out of stock',
        style: TextStyle(color: colors.error, fontWeight: FontWeight.w600),
      ),
      _ => Text('$stock'),
    };
  }
}
