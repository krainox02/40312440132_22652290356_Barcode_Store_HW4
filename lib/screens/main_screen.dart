import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';
import '../utils/validators.dart';
import '../widgets/product_cards.dart';
import '../widgets/product_table.dart';
import 'product_form_screen.dart';

/// Main screen: barcode search at the top, product grid below.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  /// From this width on there is enough room for the full table.
  static const double _tableBreakpoint = 840;

  /// Below this height (a phone in landscape mode) a floating button would
  /// cover the products, so the Add button moves to the app bar.
  static const double _shortScreenHeight = 480;

  final _barcodeController = TextEditingController();
  String? _barcodeError;

  @override
  void dispose() {
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final barcode = _barcodeController.text.trim();
    final error = Validators.barcode(barcode);
    setState(() => _barcodeError = error);
    if (error != null) return;

    FocusScope.of(context).unfocus();
    final bool found;
    try {
      found = await context.read<ProductProvider>().search(barcode);
    } catch (e) {
      debugPrint('Search failed: $e');
      _showMessage('The search could not be completed.', isError: true);
      return;
    }
    if (found || !mounted) return;

    final wantsToAdd = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.search_off),
        content: const Text(
          'Product not found. Would you like to add a new product?',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (wantsToAdd == true) await _openForm(barcode: barcode);
  }

  void _clearSearch() {
    _barcodeController.clear();
    setState(() => _barcodeError = null);
    context.read<ProductProvider>().clearSearch();
  }

  /// Opens the form in edit mode when [product] is given, otherwise in add
  /// mode. [barcode] fills the barcode field of a new product.
  Future<void> _openForm({Product? product, String? barcode}) async {
    final saved = await Navigator.push<Product>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(product: product, barcode: barcode),
      ),
    );
    if (saved == null || !mounted) return;

    if (product == null) {
      _barcodeController.clear();
      _showMessage('${saved.productName} was added.');
    } else {
      _showMessage('${saved.productName} was updated.');
    }
  }

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return AlertDialog(
          icon: const Icon(Icons.delete_outline),
          title: const Text('Delete product?'),
          content: Text(
            '${product.productName} (${product.barcodeNo}) will be '
            'permanently deleted.',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<ProductProvider>();
    try {
      await provider.deleteProduct(product.barcodeNo);
    } catch (e) {
      debugPrint('Delete failed: $e');
      _showMessage('The product could not be deleted.', isError: true);
      return;
    }
    if (!mounted) return;
    if (provider.searchedBarcode == null) _barcodeController.clear();
    _showMessage('${product.productName} was deleted.');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colors.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final isShort = MediaQuery.sizeOf(context).height < _shortScreenHeight;

    return Scaffold(
      // The keyboard covers the grid instead of squeezing it, which keeps the
      // search bar usable on small phones in landscape mode.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Barcode Store'),
        actions: [
          if (isShort)
            TextButton.icon(
              onPressed: _openForm,
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: isShort
          ? null
          : FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
            ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildSearchBar(),
            if (provider.products.isNotEmpty && !provider.hasError)
              _buildSummary(provider),
            Expanded(child: _buildProducts(provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: _barcodeController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.search,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(20),
              ],
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                labelText: 'Barcode No',
                errorText: _barcodeError,
                suffixIcon: _buildClearButton(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              onPressed: _search,
              icon: const Icon(Icons.search),
              label: const Text('Search'),
            ),
          ),
        ],
      ),
    );
  }

  /// The clear button is only visible while there is text in the field.
  Widget _buildClearButton() {
    return ValueListenableBuilder(
      valueListenable: _barcodeController,
      builder: (context, value, child) =>
          value.text.isEmpty ? const SizedBox.shrink() : child!,
      child: IconButton(
        tooltip: 'Clear search',
        icon: const Icon(Icons.clear),
        onPressed: _clearSearch,
      ),
    );
  }

  /// One line above the grid: product count or information about the search.
  Widget _buildSummary(ProductProvider provider) {
    final searched = provider.searchedBarcode;
    final count = provider.products.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            Expanded(
              child: Text(
                searched != null
                    ? 'Result for $searched'
                    : '$count ${count == 1 ? 'product' : 'products'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (searched != null)
              TextButton(
                onPressed: _clearSearch,
                child: const Text('Show all'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProducts(ProductProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.hasError) {
      return _CenteredMessage(
        icon: Icons.error_outline,
        text: 'Products could not be loaded.',
        action: OutlinedButton(
          onPressed: provider.loadProducts,
          child: const Text('Try again'),
        ),
      );
    }
    if (provider.products.isEmpty) {
      return const _CenteredMessage(
        icon: Icons.inventory_2_outlined,
        text: 'No products yet. Tap "Add Product" to create the first one.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _tableBreakpoint) {
          return ProductTable(
            products: provider.products,
            highlightedBarcode: provider.searchedBarcode,
            onEdit: (product) => _openForm(product: product),
            onDelete: _delete,
          );
        }
        return ProductCards(
          products: provider.products,
          highlightedBarcode: provider.searchedBarcode,
          onEdit: (product) => _openForm(product: product),
          onDelete: _delete,
        );
      },
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 16, 32, 88),
        child: Column(
          children: [
            Icon(icon, size: 56, color: colors.outline),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
