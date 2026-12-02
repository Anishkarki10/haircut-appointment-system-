import 'dart:convert';
import 'dart:typed_data';

class UserModel {
  String id;
  String firstName;
  String lastName;
  String contact;
  String email;
  String address;

  Uint8List? profilePhoto;

  bool appointmentReminders;
  bool bookingChanges;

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
  });

  String get name => '$firstName $lastName'.trim();

  String get phoneNumber => contact;

  Map<String, dynamic> toMap() {
    return {
      'id': this.id,
      'firstName': this.firstName,
      'lastName': this.lastName,
      'name': this.name,
      'contact': this.contact,
      'email': this.email,
      'address': this.address,

      'profilePhoto': this.profilePhoto == null
          ? null
          : base64Encode(this.profilePhoto!),

      'appointmentReminders': this.appointmentReminders,
      'bookingChanges': this.bookingChanges,
    };
  }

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

      appointmentReminders:
      map['appointmentReminders'] as bool? ?? true,

      bookingChanges:
      map['bookingChanges'] as bool? ?? true,
    );
  }
}