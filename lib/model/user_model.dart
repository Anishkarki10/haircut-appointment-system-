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

  // Barber public profile.
  String title;
  String about;
  String specialties; // comma-separated
  bool acceptingClients;
  List<String> services; // ids from serviceCatalog the barber offers

  // New barbers wait as 'pending' until an admin approves or rejects them.
  // Customers are always 'approved'.
  String approvalStatus;

  static const pendingStatus = 'pending';
  static const approvedStatus = 'approved';
  static const rejectedStatus = 'rejected';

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
    this.title = '',
    this.about = '',
    this.specialties = '',
    this.acceptingClients = true,
    this.services = const [],
    String? approvalStatus,
  }) : approvalStatus = approvalStatus ??
            (role == 'barber' ? pendingStatus : approvedStatus);

  bool get isBarber => role == 'barber';
  bool get isPending => approvalStatus == pendingStatus;
  bool get isApproved => approvalStatus == approvedStatus;
  bool get isRejected => approvalStatus == rejectedStatus;

  // Copy with some details changed; everything else is kept.
  UserModel copyWith({
    String? firstName,
    String? lastName,
    String? shopName,
    String? title,
    String? about,
    String? specialties,
    bool? acceptingClients,
    List<String>? services,
    String? approvalStatus,
  }) {
    return UserModel(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      contact: contact,
      email: email,
      address: address,
      profilePhoto: profilePhoto,
      appointmentReminders: appointmentReminders,
      bookingChanges: bookingChanges,
      role: role,
      shopName: shopName ?? this.shopName,
      title: title ?? this.title,
      about: about ?? this.about,
      specialties: specialties ?? this.specialties,
      acceptingClients: acceptingClients ?? this.acceptingClients,
      services: services ?? this.services,
      approvalStatus: approvalStatus ?? this.approvalStatus,
    );
  }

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
      'title': title,
      'about': about,
      'specialties': specialties,
      'acceptingClients': acceptingClients,
      'services': services,
      'approvalStatus': approvalStatus,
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
      title: map['title'] as String? ?? '',
      about: map['about'] as String? ?? '',
      specialties: map['specialties'] as String? ?? '',
      acceptingClients: map['acceptingClients'] as bool? ?? true,
      services: [for (final s in (map['services'] as List? ?? const [])) s.toString()],
      // Accounts saved before approvals existed count as approved.
      approvalStatus: map['approvalStatus'] as String? ?? approvedStatus,
    );
  }
}
