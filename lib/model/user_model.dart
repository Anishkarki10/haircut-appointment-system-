import 'dart:convert';
import 'dart:typed_data';

class UserModel {
  // User details saved in Firestore.
  String id;
  String firstName;
  String lastName;
  String contact;
  String email;
  String address;
  Uint8List? profilePhoto;
  bool appointmentReminders;
  bool bookingChanges;

  // Account type and shop details.
  String role;
  String shopName;

  UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.contact,
    required this.email,
    this.address = '',
    this.profilePhoto,
    this.appointmentReminders = true,
    this.bookingChanges = true,
    this.role = 'customer',
    this.shopName = '',
  });

  bool get isBarber => role == 'barber';

  // Full name for the profile screen.
  String get name => '$firstName $lastName'.trim();
  String get phoneNumber => contact;

  // Convert the user to a map before saving.
  Map<String, dynamic> toMap() {
    return {
      'id': this.id,
      'firstName': this.firstName,
      'lastName': this.lastName,
      'name': this.name,
      'contact': this.contact,
      'email': this.email,
      'address': this.address,
      'profilePhoto': profilePhoto == null ? null : base64Encode(profilePhoto!),
      'appointmentReminders': this.appointmentReminders,
      'bookingChanges': this.bookingChanges,
      'role': this.role,
      'shopName': this.shopName,
    };
  }

  // Read the saved user details.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as String,
      firstName: map['firstName'] as String? ?? '',
      lastName: map['lastName'] as String? ?? '',
      contact: map['contact'] as String? ?? '',
      email: map['email'] as String? ?? '',
      address: map['address'] as String? ?? '',
      profilePhoto: map['profilePhoto'] == null
          ? null
          : base64Decode(map['profilePhoto'] as String),
      appointmentReminders: map['appointmentReminders'] as bool? ?? true,
      bookingChanges: map['bookingChanges'] as bool? ?? true,
      role: map['role'] as String? ?? 'customer',
      shopName: map['shopName'] as String? ?? '',
    );
  }
}
