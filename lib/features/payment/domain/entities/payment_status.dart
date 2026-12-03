enum PaymentStatus {
  pending,
  success,
  failed,
  cancelled;

  static PaymentStatus fromString(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'success':
      case 'successful':
      case 'completed':
      case 'paid':
      case 'confirmed':
        return PaymentStatus.success;
      case 'failed':
      case 'error':
      case 'rejected':
      case 'declined':
      case 'expired':
        return PaymentStatus.failed;
      case 'cancelled':
      case 'canceled':
        return PaymentStatus.cancelled;
      default:
        return PaymentStatus.pending;
    }
  }
}
