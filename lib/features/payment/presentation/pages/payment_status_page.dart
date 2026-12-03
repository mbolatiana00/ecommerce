import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../cart/presentation/utils/format_ar.dart';
import '../providers/checkout_provider.dart';

class PaymentStatusPage extends ConsumerWidget {
  const PaymentStatusPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(checkoutProvider);
    final notifier = ref.read(checkoutProvider.notifier);
    final canLeave =
        s.status == CheckoutStatus.failed || s.status == CheckoutStatus.idle;

    void goHome() {
      notifier.reset();
      Navigator.of(context).popUntil((r) => r.isFirst);
    }

    return PopScope(
      canPop: canLeave,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Paiement'),
          automaticallyImplyLeading: canLeave,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _body(context, s, notifier, goHome),
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    CheckoutState s,
    CheckoutNotifier notifier,
    VoidCallback goHome,
  ) {
    final theme = Theme.of(context);

    switch (s.status) {
      case CheckoutStatus.success:
        final isCod = s.method != null && !s.method!.isMobileMoney;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 88),
            const SizedBox(height: 16),
            Text('Commande confirmée',
                style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            if (s.order != null) Text('Référence : ${s.order!.reference}'),
            if (s.order != null) Text('Total : ${formatAr(s.order!.total)}'),
            const SizedBox(height: 8),
            Text(
              isCod
                  ? 'Vous paierez en espèces à la livraison.'
                  : 'Votre paiement a bien été reçu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: goHome,
              child: const Text('Retour à la boutique'),
            ),
          ],
        );

      case CheckoutStatus.failed:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                color: theme.colorScheme.error, size: 88),
            const SizedBox(height: 16),
            Text('Paiement non abouti', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(s.error ?? 'Une erreur est survenue',
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Réessayer'),
            ),
            TextButton(onPressed: goHome, child: const Text('Annuler')),
          ],
        );

      case CheckoutStatus.awaitingPayment:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text('En attente de confirmation',
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Validez la transaction sur votre téléphone '
              '(saisissez votre code secret ${s.method?.label ?? ''}).',
              textAlign: TextAlign.center,
            ),
            if (s.order != null) ...[
              const SizedBox(height: 8),
              Text('Montant : ${formatAr(s.order!.total)}'),
            ],
            const SizedBox(height: 24),
            TextButton(
              onPressed: notifier.cancelWaiting,
              child: const Text('Annuler'),
            ),
          ],
        );

      case CheckoutStatus.creatingOrder:
      case CheckoutStatus.initiatingPayment:
      case CheckoutStatus.idle:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text(
              s.status == CheckoutStatus.creatingOrder
                  ? 'Création de la commande…'
                  : 'Envoi de la demande de paiement…',
              style: theme.textTheme.titleMedium,
            ),
          ],
        );
    }
  }
}
