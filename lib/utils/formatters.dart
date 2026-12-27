/// Formats a price with the Turkish Lira sign, e.g. ₺24.90
String formatPrice(double value) => '₺${value.toStringAsFixed(2)}';
