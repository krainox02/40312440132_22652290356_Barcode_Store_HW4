/// Validation rules of the forms.
///
/// Each method returns an error message, or null when the value is valid.
class Validators {
  const Validators._();

  static String? barcode(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter a barcode number';
    if (!RegExp(r'^[0-9]+$').hasMatch(text)) {
      return 'Barcode can contain digits only';
    }
    return null;
  }

  static String? required(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }

  static String? unitPrice(String? value) {
    if (value == null || value.trim().isEmpty) return 'Unit price is required';
    final price = parseDecimal(value);
    if (price == null) return 'Enter a valid price';
    if (price <= 0) return 'Unit price must be greater than 0';
    return null;
  }

  static String? taxRate(String? value) {
    if (value == null || value.trim().isEmpty) return 'Tax rate is required';
    final rate = int.tryParse(value.trim());
    if (rate == null) return 'Enter a whole number';
    if (rate < 0 || rate > 100) return 'Tax rate must be between 0 and 100';
    return null;
  }

  /// Stock is optional, so an empty value is valid.
  static String? stock(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final stock = int.tryParse(value.trim());
    if (stock == null) return 'Enter a whole number';
    if (stock < 0) return 'Stock cannot be negative';
    return null;
  }

  /// Reads a decimal number. Both "12.50" and "12,50" are accepted.
  static double? parseDecimal(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }
}
