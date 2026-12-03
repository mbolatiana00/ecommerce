/// Normalise un numéro malgache : +261 34 12 345 67 → 0341234567
String normalizePhone(String raw) {
  var p = raw.replaceAll(RegExp(r'[\s\-\.]'), '');
  if (p.startsWith('+261')) {
    p = '0${p.substring(4)}';
  } else if (p.startsWith('00261')) {
    p = '0${p.substring(5)}';
  } else if (p.startsWith('261') && p.length == 12) {
    p = '0${p.substring(3)}';
  }
  return p;
}

enum PaymentMethod {
  mvola(
    code: 'mvola',
    label: 'MVola',
    subtitle: 'Telma Mobile Money',
    prefixes: ['034', '038'],
  ),
  orangeMoney(
    code: 'orange_money',
    label: 'Orange Money',
    subtitle: 'Orange Madagascar',
    prefixes: ['032', '037'],
  ),
  airtelMoney(
    code: 'airtel_money',
    label: 'Airtel Money',
    subtitle: 'Airtel Madagascar',
    prefixes: ['033'],
  ),
  cashOnDelivery(
    code: 'cod',
    label: 'Paiement à la livraison',
    subtitle: 'Espèces à la réception',
    prefixes: [],
  );

  final String code;
  final String label;
  final String subtitle;
  final List<String> prefixes;

  const PaymentMethod({
    required this.code,
    required this.label,
    required this.subtitle,
    required this.prefixes,
  });

  bool get isMobileMoney => prefixes.isNotEmpty;

  String get prefixHint => prefixes.join(' ou ');

  bool isValidPhone(String raw) {
    final p = normalizePhone(raw);
    return p.length == 10 &&
        int.tryParse(p) != null &&
        prefixes.any((pre) => p.startsWith(pre));
  }

  static PaymentMethod? fromCode(String? code) {
    for (final m in values) {
      if (m.code == code) return m;
    }
    return null;
  }
}
