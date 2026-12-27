import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../utils/formatters.dart';
import 'stock_label.dart';

/// Product grid for phones and small tablets (ListView + Card).
/// Shows one card per row on phones and two cards per row on wider screens.
class ProductCards extends StatelessWidget {
  const ProductCards({
    super.key,
    required this.products,
    required this.highlightedBarcode,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Product> products;
  final String? highlightedBarcode;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onDelete;

  static const double _twoColumnBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.sizeOf(context).width >= _twoColumnBreakpoint
        ? 2
        : 1;
    final rowCount = (products.length / columns).ceil();

    return ListView.builder(
      // The bottom padding keeps the last card clear of the Add button.
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
      itemCount: rowCount,
      itemBuilder: (context, row) {
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var column = 0; column < columns; column++)
                Expanded(child: _buildCell(row * columns + column)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCell(int index) {
    if (index >= products.length) return const SizedBox.shrink();
    final product = products[index];
    return _ProductCard(
      key: ValueKey(product.barcodeNo),
      product: product,
      isHighlighted: product.barcodeNo == highlightedBarcode,
      onEdit: () => onEdit(product),
      onDelete: () => onDelete(product),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    super.key,
    required this.product,
    required this.isHighlighted,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final bool isHighlighted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final texts = Theme.of(context).textTheme;
    final secondary = texts.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Card.outlined(
      color: isHighlighted ? colors.primaryContainer : null,
      shape: isHighlighted
          ? RoundedRectangleBorder(
              side: BorderSide(color: colors.primary, width: 2),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.productName, style: texts.titleMedium),
                        const SizedBox(height: 2),
                        Text(product.category, style: secondary),
                        Text(product.barcodeNo, style: secondary),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatPrice(product.price),
                        style: texts.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatPrice(product.unitPrice)} + '
                        '${product.taxRate}% tax',
                        style: texts.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    children: [
                      Text('Stock: ', style: secondary),
                      StockLabel(stock: product.stockInfo),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
