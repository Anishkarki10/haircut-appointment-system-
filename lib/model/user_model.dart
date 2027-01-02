// Used by Customer, barber and admin · Login, Profile and Registration Review.
// Reads account details, role and approval status from a user record.
// Stores user details and converts them to and from the Firebase user document.
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/service_catalog.dart';

class UserModel {
  // User details saved in Firestore.
  String id;
  String firstName;
  String lastName;
  String contact;
  String email;
  String address;
  Uint8List? profilePhoto; // Existing Base64 photos.
  String? profilePhotoUrl; // New customer photos use Cloudinary.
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
  List<String> services; // ids the salon offers, shared or its own
  // The barber's own price per service in rupees, e.g. {'haircut': 800}.
  // A service missing here uses its standard catalog price.
  Map<String, int> prices;
  // The salon's own length per standard service, e.g. {'haircut': 45}.
  // A service missing here takes its standard time.
  Map<String, int> durations;
  // Services the salon added itself, offered or not.
  List<CatalogService> ownServices;

  // New barbers wait as 'pending' until an admin approves or rejects them.
  // Customers are always 'approved'.
  String approvalStatus;

  static const pendingStatus = 'pending';
  static const approvedStatus = 'approved';
  static const rejectedStatus = 'rejected';

  // Why the admin rejected the salon, shown to the owner at login.
  // Only an admin saves it, so toMap() leaves it out.
  String rejectionReason;
  // US #83: when the salon signed up. Null for salons from before this was
  // saved. Set once at sign up, so toMap() leaves it out.
  DateTime? appliedAt;
  static const maxRejectionReason = 300;
  // Separates the 'barber-rejected' login error from the reason.
  static const rejectionMarker = '::reason::';

  UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.contact,
    required this.email,
    this.address = '',
    this.profilePhoto,
    this.profilePhotoUrl,
    this.appointmentReminders = true,
    this.bookingChanges = true,
    this.role = 'customer',
    this.shopName = '',
    this.title = '',
    this.about = '',
    this.specialties = '',
    this.acceptingClients = true,
    this.services = const [],
    this.prices = const {},
    this.durations = const {},
    this.ownServices = const [],
    String? approvalStatus,
    this.rejectionReason = '',
    this.appliedAt,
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
    Map<String, int>? prices,
    Map<String, int>? durations,
    List<CatalogService>? ownServices,
    String? approvalStatus,
    String? rejectionReason,
  }) {
    // Fill the model with the current values and any updated fields.
    return UserModel(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      contact: contact,
      email: email,
      address: address,
      profilePhoto: profilePhoto,
      profilePhotoUrl: profilePhotoUrl,
      appointmentReminders: appointmentReminders,
      bookingChanges: bookingChanges,
      role: role,
      shopName: shopName ?? this.shopName,
      title: title ?? this.title,
      about: about ?? this.about,
      specialties: specialties ?? this.specialties,
      acceptingClients: acceptingClients ?? this.acceptingClients,
      services: services ?? this.services,
      prices: prices ?? this.prices,
      durations: durations ?? this.durations,
      ownServices: ownServices ?? this.ownServices,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      appliedAt: appliedAt,
    );
  }

  // Full name for the profile screen.
  String get name => '$firstName $lastName'.trim();
  String get phoneNumber => contact;

  // Convert the user to a map before saving.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'name': name,
      'contact': contact,
      'email': email,
      'address': address,
      'profilePhoto': profilePhotoUrl ??
          (profilePhoto == null ? null : base64Encode(profilePhoto!)),
      'appointmentReminders': appointmentReminders,
      'bookingChanges': bookingChanges,
      'role': role,
      'shopName': shopName,
      'title': title,
      'about': about,
      'specialties': specialties,
      'acceptingClients': acceptingClients,
      'services': services,
      'prices': prices,
      // Left out until the salon changes a time, like older profiles.
      if (durations.isNotEmpty) 'durations': durations,
      'ownServices': ownServicesToMap(ownServices),
      'approvalStatus': approvalStatus,
    };
  }

  // Read the saved prices. Older profiles have none.
  static Map<String, int> readPrices(Object? saved) {
    final prices = <String, int>{};
    if (saved is Map) {
      for (final entry in saved.entries) {
        if (entry.value is int) prices[entry.key.toString()] = entry.value as int;
      }
    }
    return prices;
  }

  // Read the saved user details.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    final applied = map['appliedAt'];
    final saved = map['profilePhoto'];
    String? photoUrl;
    Uint8List? photo;
    if (saved is String && saved.isNotEmpty) {
      // New photos use a Cloudinary URL; older saved photos may still contain encoded image bytes.
      if (saved.startsWith('https://res.cloudinary.com/')) {
        photoUrl = saved;
      } else {
        try {
          photo = base64Decode(saved);
        } on FormatException {
          // A damaged photo should not prevent sign-in.
          photo = null;
        }
      }
    }

    return UserModel(
      id: map['id'] as String,
      firstName: map['firstName'] as String? ?? '',
      lastName: map['lastName'] as String? ?? '',
      contact: map['contact'] as String? ?? '',
      email: map['email'] as String? ?? '',
      address: map['address'] as String? ?? '',
      profilePhoto: photo,
      profilePhotoUrl: photoUrl,
      appointmentReminders: map['appointmentReminders'] as bool? ?? true,
      bookingChanges: map['bookingChanges'] as bool? ?? true,
      role: map['role'] as String? ?? 'customer',
      shopName: map['shopName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      about: map['about'] as String? ?? '',
      specialties: map['specialties'] as String? ?? '',
      acceptingClients: map['acceptingClients'] as bool? ?? true,
      services: [for (final s in (map['services'] as List? ?? const [])) s.toString()],
      prices: readPrices(map['prices']),
      durations: readPrices(map['durations']),
      ownServices: readOwnServices(map['ownServices']),
      // Accounts saved before approvals existed count as approved.
      approvalStatus: map['approvalStatus'] as String? ?? approvedStatus,
      rejectionReason: map['rejectionReason'] as String? ?? '',
      appliedAt: applied is Timestamp ? applied.toDate() : null,
    );
  }
}