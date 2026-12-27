import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/product_dao.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// The same form is used for adding and editing.
///
/// Edit mode: [product] is given and its values are updated.
/// Add mode: [product] is null, [barcode] can fill the barcode field.
///
/// Returns the saved [Product], or null if the form was cancelled.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product, this.barcode});

  final Product? product;
  final String? barcode;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  static const List<String> _categories = [
    'Bakery',
    'Beverages',
    'Cleaning',
    'Dairy',
    'Electronics',
    'Food',
    'Fruit & Vegetables',
    'Personal Care',
    'Snacks',
    'Stationery',
  ];

  final _formKey = GlobalKey<FormState>();

  late final _barcodeController = TextEditingController(
    text: widget.product?.barcodeNo ?? widget.barcode,
  );
  late final _nameController = TextEditingController(
    text: widget.product?.productName,
  );
  late final _categoryController = TextEditingController(
    text: widget.product?.category,
  );
  late final _unitPriceController = TextEditingController(
    text: widget.product?.unitPrice.toStringAsFixed(2),
  );
  late final _taxRateController = TextEditingController(
    text: widget.product?.taxRate.toString(),
  );
  late final _stockController = TextEditingController(
    text: widget.product?.stockInfo?.toString(),
  );
  final _priceController = TextEditingController();
  final _categoryFocusNode = FocusNode();

  /// Barcode that the database rejected because it is already in use.
  String? _duplicateBarcode;
  bool _isSaving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    _updatePrice();
    _unitPriceController.addListener(_updatePrice);
    _taxRateController.addListener(_updatePrice);
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _unitPriceController.dispose();
    _taxRateController.dispose();
    _stockController.dispose();
    _priceController.dispose();
    _categoryFocusNode.dispose();
    super.dispose();
  }

  /// Price = unit price + tax. It is recalculated while the user is typing.
  void _updatePrice() {
    final isValid =
        Validators.unitPrice(_unitPriceController.text) == null &&
        Validators.taxRate(_taxRateController.text) == null;
    _priceController.text = isValid ? formatPrice(_calculatePrice()) : '';
  }

  double _calculatePrice() {
    return Product.calculatePrice(
      Validators.parseDecimal(_unitPriceController.text)!,
      int.parse(_taxRateController.text),
    );
  }

  String? _validateBarcode(String? value) {
    final error = Validators.barcode(value);
    if (error != null) return error;
    if (value == _duplicateBarcode) return 'This barcode is already in use';
    return null;
  }

  /// Shows the error texts and scrolls to the first invalid field.
  bool _validateForm() {
    final invalidFields = _formKey.currentState!.validateGranularly();
    if (invalidFields.isEmpty) return true;
    Scrollable.ensureVisible(
      invalidFields.first.context,
      alignment: 0.1,
      duration: const Duration(milliseconds: 250),
    );
    return false;
  }

  Future<void> _save() async {
    if (_isSaving || !_validateForm()) return;

    final stockText = _stockController.text.trim();
    final product = Product(
      barcodeNo: _barcodeController.text,
      productName: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      unitPrice: Validators.parseDecimal(_unitPriceController.text)!,
      taxRate: int.parse(_taxRateController.text),
      price: _calculatePrice(),
      stockInfo: stockText.isEmpty ? null : int.parse(stockText),
    );

    setState(() => _isSaving = true);
    final provider = context.read<ProductProvider>();
    try {
      if (_isEditing) {
        await provider.updateProduct(product);
      } else {
        await provider.addProduct(product);
      }
      if (mounted) Navigator.pop(context, product);
    } on DuplicateBarcodeException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _duplicateBarcode = e.barcodeNo;
      _validateForm();
    } catch (e) {
      debugPrint('Save failed: $e');
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('The product could not be saved. Try again.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Product' : 'Add Product')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                // Keeps the fields readable on wide screens.
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    _buildBarcodeField(),
                    _buildNameField(),
                    _buildCategoryField(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(child: _buildUnitPriceField()),
                        Expanded(child: _buildTaxRateField()),
                      ],
                    ),
                    _buildPriceField(),
                    _buildStockField(),
                    _buildButtons(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBarcodeField() {
    return TextFormField(
      controller: _barcodeController,
      // The barcode is the primary key, so it stays fixed while editing.
      readOnly: _isEditing,
      canRequestFocus: !_isEditing,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: _validateBarcode,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(20),
      ],
      decoration: InputDecoration(
        labelText: 'Barcode No *',
        filled: _isEditing,
        helperText: _isEditing ? 'The barcode cannot be changed' : null,
      ),
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) => Validators.required(value, 'Product name'),
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.next,
      inputFormatters: [LengthLimitingTextInputFormatter(100)],
      decoration: const InputDecoration(labelText: 'Product Name *'),
    );
  }

  /// Suggests common categories, but any other text can be entered too.
  Widget _buildCategoryField() {
    return LayoutBuilder(
      builder: (context, constraints) => Autocomplete<String>(
        textEditingController: _categoryController,
        focusNode: _categoryFocusNode,
        optionsBuilder: (value) {
          final text = value.text.trim().toLowerCase();
          return _categories.where((c) => c.toLowerCase().contains(text));
        },
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: constraints.maxWidth,
              height: options.length > 4 ? 200 : options.length * 48,
              child: ListView(
                padding: EdgeInsets.zero,
                itemExtent: 48,
                children: [
                  for (final option in options)
                    ListTile(
                      title: Text(option),
                      onTap: () => onSelected(option),
                    ),
                ],
              ),
            ),
          ),
        ),
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) => Validators.required(value, 'Category'),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(50)],
            decoration: const InputDecoration(
              labelText: 'Category *',
              hintText: 'Choose or type a category',
            ),
          );
        },
      ),
    );
  }

  // The number fields let the user type a minus sign on purpose, so that a
  // negative value gets a clear error message instead of being ignored.

  Widget _buildUnitPriceField() {
    return TextFormField(
      controller: _unitPriceController,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: Validators.unitPrice,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      textInputAction: TextInputAction.next,
      inputFormatters: [_allowOnly(RegExp(r'^-?\d{0,9}([.,]\d{0,2})?$'))],
      decoration: const InputDecoration(
        labelText: 'Unit Price *',
        prefixText: '₺ ',
        errorMaxLines: 2,
      ),
    );
  }

  Widget _buildTaxRateField() {
    return TextFormField(
      controller: _taxRateController,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: Validators.taxRate,
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      textInputAction: TextInputAction.next,
      inputFormatters: [_allowOnly(RegExp(r'^-?\d{0,3}$'))],
      decoration: const InputDecoration(
        labelText: 'Tax Rate *',
        suffixText: '%',
        errorMaxLines: 2,
      ),
    );
  }

  Widget _buildPriceField() {
    return TextFormField(
      controller: _priceController,
      readOnly: true,
      canRequestFocus: false,
      decoration: const InputDecoration(
        labelText: 'Price (tax included)',
        filled: true,
        helperText: 'Calculated from the unit price and the tax rate',
      ),
    );
  }

  Widget _buildStockField() {
    return TextFormField(
      controller: _stockController,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: Validators.stock,
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _save(),
      inputFormatters: [_allowOnly(RegExp(r'^-?\d{0,9}$'))],
      decoration: const InputDecoration(labelText: 'Stock (optional)'),
    );
  }

  Widget _buildButtons() {
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ),
        Expanded(
          child: FilledButton(
            onPressed: _isSaving ? null : _save,
            child: const Text('Save'),
          ),
        ),
      ],
    );
  }

  /// Ignores a key press if the resulting text would not match [pattern].
  TextInputFormatter _allowOnly(RegExp pattern) {
    return TextInputFormatter.withFunction(
      (oldValue, newValue) =>
          pattern.hasMatch(newValue.text) ? newValue : oldValue,
    );
  }
}
