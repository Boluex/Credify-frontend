final _amountPattern = RegExp(r'^(-?)(\d+)(\.\d+)?$');

/// Exact string-based money formatting (never parses through double).
String formatMoney(String currency, String amount) {
  final trimmed = amount.trim();
  final match = _amountPattern.firstMatch(trimmed);
  if (match == null) return '$currency $amount';
  final negative = match.group(1) == '-';
  final whole = match.group(2)!;
  final fraction = match.group(3) ?? '';
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(whole[i]);
  }
  final prefix = currency == 'NGN' ? '₦' : '$currency ';
  return '${negative ? '−' : ''}$prefix${buffer.toString()}$fraction';
}

String initialsOf(String fullName) {
  final parts = fullName
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'C';
  return parts
      .take(2)
      .map((part) => String.fromCharCode(part.runes.first))
      .join()
      .toUpperCase();
}

String greeting(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}
