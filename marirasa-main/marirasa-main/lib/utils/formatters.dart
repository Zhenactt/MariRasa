/// Formats numeric currency values with dot thousands separators (e.g. `125.000`).
String formatPrice(num price) {
  final rounded = price.round();
  final prefix = rounded < 0 ? '-' : '';
  final digits = rounded.abs().toString();
  final buffer = StringBuffer(prefix);
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
