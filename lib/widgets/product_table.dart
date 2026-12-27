import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../utils/formatters.dart';
import 'stock_label.dart';

/// Product grid for large tablets and landscape screens (DataTable).
class ProductTable extends StatelessWidget {
  const ProductTable({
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // The bottom padding keeps the last row clear of the Add button.
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      child: Card.outlined(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Fills the whole width, scrolls sideways if it does not fit.
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  columnSpacing: 20,
                  dataRowMinHeight: 52,
                  dataRowMaxHeight: double.infinity,
                  columns: const [
                    DataColumn(label: Text('Barcode No')),
                    DataColumn(label: Text('Product Name')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Unit Price'), numeric: true),
                    DataColumn(label: Text('Tax'), numeric: true),
                    DataColumn(label: Text('Price'), numeric: true),
                    DataColumn(label: Text('Stock'), numeric: true),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: [
                    for (final product in products) _buildRow(context, product),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  DataRow _buildRow(BuildContext context, Product product) {
    final colors = Theme.of(context).colorScheme;
    final isHighlighted = product.barcodeNo == highlightedBarcode;

    return DataRow(
      key: ValueKey(product.barcodeNo),
      color: isHighlighted
          ? WidgetStatePropertyAll(colors.primaryContainer)
          : null,
      cells: [
        DataCell(Text(product.barcodeNo)),
        DataCell(_wrappingText(product.productName, maxWidth: 220)),
        DataCell(_wrappingText(product.category, maxWidth: 140)),
        DataCell(Text(formatPrice(product.unitPrice))),
        DataCell(Text('${product.taxRate}%')),
        DataCell(
          Text(
            formatPrice(product.price),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        DataCell(StockLabel(stock: product.stockInfo)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                color: colors.primary,
                onPressed: () => onEdit(product),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                color: colors.error,
                onPressed: () => onDelete(product),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Long texts continue on the next line instead of widening the table.
  Widget _wrappingText(String text, {required double maxWidth}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text),
      ),
    );
  }
}
