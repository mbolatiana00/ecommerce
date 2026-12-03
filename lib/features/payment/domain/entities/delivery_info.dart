class DeliveryInfo {
  final String fullName;
  final String phone;
  final String address;
  final String zone;
  final String? note;

  const DeliveryInfo({
    required this.fullName,
    required this.phone,
    required this.address,
    required this.zone,
    this.note,
  });
}
