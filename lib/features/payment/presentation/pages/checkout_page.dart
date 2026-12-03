import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../cart/presentation/providers/cart_providers.dart';
import '../../../cart/presentation/providers/order_providers.dart';
import '../../../cart/presentation/utils/format_ar.dart';
import '../../domain/entities/delivery_info.dart';
import '../../domain/entities/payment_method.dart';
import '../providers/checkout_provider.dart';
import '../providers/payment_providers.dart';
import '../widgets/payment_method_tile.dart';
import 'payment_status_page.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _note = TextEditingController();
  final _momoPhone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _note.dispose();
    _momoPhone.dispose();
    super.dispose();
  }

  void _selectMethod(PaymentMethod m) {
    ref.read(selectedPaymentMethodProvider.notifier).state = m;
    if (m.isMobileMoney && _momoPhone.text.isEmpty) {
      _momoPhone.text = _phone.text;
    }
  }

  void _submit() {
    final method = ref.read(selectedPaymentMethodProvider);
    if (method == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisissez un mode de paiement')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (ref.read(checkoutProvider).isBusy) return;

    final zone = ref.read(deliveryZoneProvider);
    final note = _note.text.trim();
    final delivery = DeliveryInfo(
      fullName: _name.text.trim(),
      phone: normalizePhone(_phone.text),
      address: _address.text.trim(),
      zone: zone.label,
      note: note.isEmpty ? null : note,
    );

    ref.read(checkoutProvider.notifier).submit(
          delivery: delivery,
          method: method,
          phone: method.isMobileMoney ? normalizePhone(_momoPhone.text) : null,
        );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PaymentStatusPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final method = ref.watch(selectedPaymentMethodProvider);
    final zone = ref.watch(deliveryZoneProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final delivery = ref.watch(deliveryFeeProvider);
    final total = ref.watch(orderTotalProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Finaliser la commande')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Livraison', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nom complet',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Entrez votre nom complet'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Téléphone de contact',
                hintText: '034 12 345 67',
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final p = normalizePhone(v ?? '');
                final ok = p.length == 10 &&
                    int.tryParse(p) != null &&
                    p.startsWith('03');
                return ok ? null : 'Numéro malgache invalide (ex : 034 12 345 67)';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Adresse de livraison',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 5)
                  ? 'Entrez une adresse précise'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<DeliveryZone>(
              value: zone,
              decoration: const InputDecoration(
                labelText: 'Zone de livraison',
                prefixIcon: Icon(Icons.map_outlined),
                border: OutlineInputBorder(),
              ),
              items: DeliveryZone.values
                  .map((z) => DropdownMenuItem(
                        value: z,
                        child: Text('${z.label} (${formatAr(z.fee)})'),
                      ))
                  .toList(),
              onChanged: (z) {
                if (z != null) {
                  ref.read(deliveryZoneProvider.notifier).state = z;
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Note pour le livreur (optionnel)',
                prefixIcon: Icon(Icons.notes_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Text('Mode de paiement',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final m in PaymentMethod.values)
              PaymentMethodTile(
                method: m,
                selected: method == m,
                onTap: () => _selectMethod(m),
              ),
            if (method != null && method.isMobileMoney) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _momoPhone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Numéro ${method.label}',
                  helperText: 'Doit commencer par ${method.prefixHint}',
                  prefixIcon: const Icon(Icons.smartphone),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => method.isValidPhone(v ?? '')
                    ? null
                    : 'Numéro ${method.label} invalide (${method.prefixHint})',
              ),
            ],
            const SizedBox(height: 24),
            _row('Sous-total', formatAr(subtotal)),
            _row('Livraison', delivery == 0 ? 'Offerte' : formatAr(delivery)),
            const Divider(),
            _row('Total', formatAr(total), bold: true),
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: Material(
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: subtotal > 0 && method != null ? _submit : null,
              child: Text(
                method != null && !method.isMobileMoney
                    ? 'Confirmer la commande • ${formatAr(total)}'
                    : 'Payer ${formatAr(total)}',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }
}
