// Used by Barber · Today and Appointment Details.
// Stores appointment times and booking status for the daily list.

enum BookingStatus { pending, confirmed, completed, noShow, cancelled }

extension BookingStatusLabel on BookingStatus {
  String get label => switch (this) {
    BookingStatus.pending => 'Pending',
    BookingStatus.confirmed => 'Confirmed',
    BookingStatus.completed => 'Completed',
    BookingStatus.noShow => 'No-show',
    BookingStatus.cancelled => 'Cancelled',
  };
}


class BookingModel {
  const BookingModel({
    required this.id,
    required this.barberId,
    required this.customerName,
    required this.customerPhone,
    required this.service,
    required this.price,
    required this.durationMinutes,
    required this.startTime,
    required this.status,
    this.notes,
  });

  final String id;
  final String barberId;
  final String customerName;
  final String customerPhone;
  final String service;
  final int price;
  final int durationMinutes;
  final DateTime startTime;
  final BookingStatus status;
  final String? notes;

  DateTime get endTime => startTime.add(Duration(minutes: durationMinutes));

  BookingModel copyWith({BookingStatus? status}) => BookingModel(
    id: id,
    barberId: barberId,
    customerName: customerName,
    customerPhone: customerPhone,
    service: service,
    price: price,
    durationMinutes: durationMinutes,
    startTime: startTime,
    status: status ?? this.status,
    notes: notes,
  );

  Map<String, dynamic> toMap() => {
    'barberId': barberId,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'service': service,
    'price': price,
    'durationMinutes': durationMinutes,
    'startTime': startTime.millisecondsSinceEpoch,
    'status': status.name,
    'notes': notes,
  };

  factory BookingModel.fromMap(String id, Map<String, dynamic> map) => BookingModel(
    id: id,
    barberId: map['barberId'] as String? ?? '',
    customerName: map['customerName'] as String? ?? '',
    customerPhone: map['customerPhone'] as String? ?? '',
    service: map['service'] as String? ?? '',
    price: (map['price'] as num?)?.toInt() ?? 0,
    durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 30,
    startTime: DateTime.fromMillisecondsSinceEpoch((map['startTime'] as num?)?.toInt() ?? 0),
    status: BookingStatus.values.firstWhere(
          (s) => s.name == map['status'],
      orElse: () => BookingStatus.pending,
    ),
    notes: map['notes'] as String?,
  );
}
