abstract final class DollarAmount {
  static final _shape = RegExp(r'^\d{0,7}(\.\d{0,2})?$');

  static String typed(String next, {required String previous}) {
    final cleaned = next.replaceAll(',', '.');
    if (!_shape.hasMatch(cleaned)) return previous;
    return cleaned.startsWith('.') ? '0$cleaned' : cleaned;
  }

  static int cents(String text) {
    final parts = text.split('.');
    final whole = int.tryParse(parts.first.isEmpty ? '0' : parts.first) ?? 0;
    final fraction = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    return whole * 100 + int.parse(fraction);
  }

  static String decimal(int cents) => '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
}
