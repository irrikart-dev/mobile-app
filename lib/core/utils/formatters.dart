/// Formats a rupee amount as `₹1,299` (Indian digit grouping: the last 3
/// digits, then groups of 2). The catalogue and cart APIs allow up to 2
/// decimal places; a whole-number amount is shown with none, a fractional
/// one keeps exactly 2 (`₹1,299.50`), never a trailing `.00`.
String formatInr(num amount) {
  final isNegative = amount < 0;
  final abs = amount.abs();
  final whole = abs.truncate();
  final cents = ((abs - whole) * 100).round();

  final digits = whole.toString();
  final buffer = StringBuffer();

  if (digits.length <= 3) {
    buffer.write(digits);
  } else {
    final last3 = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    for (var i = 0; i < rest.length; i++) {
      final posFromEnd = rest.length - i;
      buffer.write(rest[i]);
      if (posFromEnd > 1 && posFromEnd % 2 == 1) buffer.write(',');
    }
    buffer.write(',$last3');
  }

  final decimals = cents == 0 ? '' : '.${cents.toString().padLeft(2, '0')}';
  return '${isNegative ? '-' : ''}₹$buffer$decimals';
}

/// e.g. `PackUnit.piece` string `"piece"` -> `"/ piece"`.
String formatUnit(String unit) => '/ $unit';

/// A quantity in the unit it's sold by: `3 m`, `5 kg`, `2 L`,
/// `4 pieces`, `2 packs of 4`. [unit] is a variant's unit label (`piece`,
/// `pack`, `meter`, `kg`, `litre`, or `pack of N`).
String formatQuantity(num qty, String? unit) {
  final u = (unit ?? 'piece').trim().toLowerCase();
  final n = qty == qty.roundToDouble() ? qty.toInt().toString() : '$qty';
  final one = qty == 1;
  if (u.startsWith('pack of ')) {
    return '$n ${one ? 'pack' : 'packs'} ${u.substring(5)}';
  }
  return switch (u) {
    'meter' || 'metre' || 'mtr' || 'm' => '$n m',
    'kg' => '$n kg',
    'litre' || 'liter' || 'l' => '$n L',
    'piece' || 'pc' || 'pcs' => '$n ${one ? 'piece' : 'pieces'}',
    'pack' => '$n ${one ? 'pack' : 'packs'}',
    _ => '$n $u',
  };
}
