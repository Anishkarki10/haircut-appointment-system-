// One customer booking, as the salon sees it on the Today tab.
// The customer booking screen saves these in Firestore "bookings".
class BarberBookingModel {
  String id;
  String barberId;
  String customerName;
  String service;
  int price;
  String date; // 'yyyy-MM-dd' in Nepal time
  int startMinute; // minutes after midnight, e.g. 13:00 = 780
  int durationMinutes;
  String status; // pending, confirmed, completed, noShow, cancelled
  bool walkIn; // added by the salon for someone at the door

  BarberBookingModel({
    required this.id,
    required this.barberId,
    required this.customerName,
    required this.service,
    required this.price,
    required this.date,
    required this.startMinute,
    required this.durationMinutes,
    required this.status,
    this.walkIn = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'barberId': barberId,
      'customerName': customerName,
      'service': service,
      'price': price,
      'date': date,
      'startMinute': startMinute,
      'durationMinutes': durationMinutes,
      'status': status,
      'walkIn': walkIn,
    };
  }

  factory BarberBookingModel.fromMap(String id, Map<String, dynamic> map) {
    return BarberBookingModel(
      id: id,
      barberId: map['barberId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? 'Customer',
      service: map['service'] as String? ?? '',
      price: map['price'] as int? ?? 0,
      date: map['date'] as String? ?? '',
      startMinute: map['startMinute'] as int? ?? 0,
      durationMinutes: map['durationMinutes'] as int? ?? 30,
      status: map['status'] as String? ?? 'confirmed',
      walkIn: map['walkIn'] == true,
    );
  }
}
