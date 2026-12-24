// One booking as the admin sees it: any salon, any customer.
class AdminBooking {
  const AdminBooking({
    required this.id,
    required this.shopName,
    required this.customerName,
    required this.service,
    required this.price,
    required this.date,
    required this.startMinute,
    required this.status,
    this.walkIn = false,
    this.customerId = '',
    this.customerPhone = '',
  });

  final String id;
  final String customerId;
  final String customerPhone;
  final String shopName;
  final String customerName;
  final String service;
  final int price;
  final String date; // 'yyyy-MM-dd' in Nepal time
  final int startMinute; // minutes after midnight
  final String status; // pending, confirmed, completed, noShow, cancelled
  final bool walkIn;

  // 780 -> 1:00 PM
  String get startLabel {
    final hour = startMinute ~/ 60;
    final minute = (startMinute % 60).toString().padLeft(2, '0');
    final shown = hour % 12 == 0 ? 12 : hour % 12;
    return '$shown:$minute ${hour < 12 ? 'AM' : 'PM'}';
  }

  String get statusLabel => switch (status) {
        'pending' => 'Pending',
        'completed' => 'Completed',
        'noShow' => 'No-show',
        'cancelled' => 'Cancelled',
        _ => 'Confirmed',
      };

  factory AdminBooking.fromMap(String id, Map<String, dynamic> map) {
    return AdminBooking(
      id: id,
      shopName: map['shopName'] as String? ?? 'Salon',
      customerName: map['customerName'] as String? ?? 'Customer',
      service: map['service'] as String? ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      date: map['date'] as String? ?? '',
      startMinute: (map['startMinute'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'confirmed',
      walkIn: map['walkIn'] == true,
      customerId: map['customerId'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
    );
  }
}
