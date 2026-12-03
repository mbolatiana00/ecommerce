
import 'package:ecommerce/core/network/formatter_ariary.dart';
import 'package:ecommerce/core/theme/ecommerce_theme.dart';
import 'package:ecommerce/features/product/presentation/providers/order_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class OrderSummary extends ConsumerWidget {
  final bool plain;

  const OrderSummary({super.key, this.plain = false});

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 16 : 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? const Color(0xFF1F1F2B) : Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 17 : 14,
              fontWeight: FontWeight.w800,
              color: color ?? const Color(0xFF1F1F2B),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(cartSubtotalProvider);
    final fee = ref.watch(deliveryFeeProvider);
    final total = ref.watch(orderTotalProvider);

    final content = Column(
      children: [
        _row("Sous-total", formatAr(sub)),
        _row(
          "Livraison",
          fee == 0 ? "Offerte" : formatAr(fee),
          color: fee == 0 ? const Color(0xFF15803D) : null,
        ),
        const Divider(height: 20),
        _row("Total", formatAr(total), bold: true, color: AppTheme.primary),
      ],
    );
    if (plain) return content;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: content,
    );
  }
}
