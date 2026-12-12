abstract final class NairaAmount {
  static const maximum = 50000;

  static int? read(String text) => int.tryParse(text.replaceAll(RegExp(r'[,\s₦]'), ''));

  static String? problem(int? naira) {
    if (naira == null || naira <= 0) return null;
    if (naira > maximum) return 'The most you can add at once is ₦50,000.';
    return null;
  }

  static bool isValid(int? naira) => naira != null && naira > 0 && naira <= maximum;
}
