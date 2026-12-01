import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';

import '../widgets/custom_appbar.dart';
import '../widgets/custom_bottom_navbar.dart';
import '../widgets/shop_card.dart';
import '../widgets/shop_model.dart';
import '../widgets/workplace_signin_sheet.dart';

import 'edit_profile_screen.dart';
import 'customer_profile_screen.dart';

class CustomerDiscoverScreen extends StatefulWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  State<CustomerDiscoverScreen> createState() =>
      _CustomerDiscoverScreenState();
}

class _CustomerDiscoverScreenState
    extends State<CustomerDiscoverScreen> {

  final searchController = TextEditingController();

  int selectedIndex = 0;

  String currentRole = 'Customer';
  String areaName = 'Camden';

  // ---------------- Customer Information ----------------

  String firstName = 'Bardan';
  String lastName = 'Ali';
  String email = 'bardan@email.com';
  String phoneNumber = '07123 456789';
  String address = '';

  Uint8List? profilePhoto;

  bool isEditingProfile = false;

  // ---------------- Notification Preferences ----------------

  bool appointmentReminders = true;
  bool bookingChanges = true;

  // ---------------- Temporary Shop Data ----------------

  final List<ShopModel> shops = demoShops();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ---------------- Show Message ----------------

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // ---------------- Workspace Switching ----------------

  Future<void> openWorkspaceSwitcher() async {
    FocusScope.of(context).unfocus();

    await WorkspaceSignInSheet.show(
      context,

      initialRole: currentRole,

      onSuccess: (role, idOrEmail, password) {
        if (!mounted) return;

        setState(() {
          currentRole = role;
        });

        showMessage(
          '$role workspace selected (UI demo)',
        );

        // LATER:
        // Authenticate credentials using backend.
        // Verify the user's role and permissions.
        // Navigate to the appropriate dashboard.
      },
    );
  }

  // ---------------- Profile Navigation ----------------

  void openEditProfile() {
    setState(() {
      isEditingProfile = true;
    });
  }

  void closeEditProfile() {
    FocusScope.of(context).unfocus();

    setState(() {
      isEditingProfile = false;
    });
  }

  // ---------------- Save Profile ----------------

  void saveProfile(
      String newFirstName,
      String newLastName,
      String newEmail,
      String newPhone,
      String newAddress,
      Uint8List? newProfilePhoto,
      ) {
    setState(() {
      firstName = newFirstName;
      lastName = newLastName;
      email = newEmail;
      phoneNumber = newPhone;
      address = newAddress;

      profilePhoto = newProfilePhoto;

      isEditingProfile = false;
    });

    showMessage('Profile updated for this session');
  }

  // ---------------- Notification Actions ----------------

  void updateAppointmentReminders(bool value) {
    setState(() {
      appointmentReminders = value;
    });
  }

  void updateBookingChanges(bool value) {
    setState(() {
      bookingChanges = value;
    });
  }

  // ---------------- Favourite Action ----------------

  void toggleFavourite(ShopModel shop) {
    setState(() {
      shop.isFavourite = !shop.isFavourite;
    });
  }

  // ---------------- Bottom Navigation ----------------

  void changeTab(int index) {
    FocusScope.of(context).unfocus();

    setState(() {
      selectedIndex = index;
    });
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    final pages = [
      // Discover
      Builder(
        builder: (context) => discoverPage(context),
      ),

      // Map - Temporary
      const Center(
        child: Text('Map'),
      ),

      // Bookings - Temporary
      const Center(
        child: Text('Bookings'),
      ),

      // Customer Profile
      CustomerProfileScreen(
        firstName: firstName,
        lastName: lastName,
        email: email,
        phoneNumber: phoneNumber,
        address: address,
        profilePhoto: profilePhoto,

        onEditProfile: openEditProfile,

        appointmentReminders: appointmentReminders,
        bookingChanges: bookingChanges,

        onRemindersChanged: updateAppointmentReminders,
        onBookingChangesChanged: updateBookingChanges,

        onSwitchWorkspace: openWorkspaceSwitcher,
      ),
    ];

    return PopScope(
      canPop: !isEditingProfile,

      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && isEditingProfile) {
          closeEditProfile();
        }
      },

      child: Scaffold(
        // Allows content to appear behind the glass navbar
        extendBody: !isEditingProfile,

        backgroundColor:
        isEditingProfile || selectedIndex == 3
            ? AppColors.background
            : AppColors.surface,

        // Hide bottom navbar on Edit Profile
        bottomNavigationBar: isEditingProfile
            ? null
            : CustomBottomNav(
          currentIndex: selectedIndex,
          onTap: changeTab,
        ),

        body: SafeArea(
          // Floating navbar handles the bottom safe area
          bottom: isEditingProfile,

          child: Column(
            children: [
              // Shared logo-only top navbar
              const CustomAppBar(),

              // Current page
              Expanded(
                child: isEditingProfile
                    ? EditProfileScreen(
                  firstName: firstName,
                  lastName: lastName,
                  email: email,
                  phoneNumber: phoneNumber,
                  address: address,
                  profilePhoto: profilePhoto,

                  onBack: closeEditProfile,
                  onSave: saveProfile,
                )
                    : pages[selectedIndex],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Discover Page ----------------

  Widget discoverPage(BuildContext context) {
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        15,
        15,
        15,
        15 + bottomPadding,
      ),

      keyboardDismissBehavior:
      ScrollViewKeyboardDismissBehavior.onDrag,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // Page heading
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    Text(
                      'NEAR ${areaName.toUpperCase()}',

                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Find your next cut.',

                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              circleButton(
                Icons.notifications_none,

                    () {
                  showMessage(
                    'Notifications are coming soon',
                  );
                },

                tooltip: 'Notifications',
                showBadge: true,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Search bar
          searchRow(),

          const SizedBox(height: 16),

          // Face scan banner
          faceScanBanner(),

          const SizedBox(height: 24),

          // Nearby shops heading
          Row(
            mainAxisAlignment:
            MainAxisAlignment.spaceBetween,

            children: [
              const Text(
                'Nearby shops',

                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              TextButton.icon(
                onPressed: () => changeTab(1),

                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),

                icon: const Icon(
                  Icons.map_outlined,
                  size: 18,
                ),

                label: const Text('Map'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Shops
          shopList(),
        ],
      ),
    );
  }

  // ---------------- Search Bar ----------------

  Widget searchRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: searchController,

            onChanged: (_) {
              setState(() {});
            },

            textInputAction: TextInputAction.search,

            decoration: InputDecoration(
              hintText: 'Shop or area',

              prefixIcon: const Icon(
                Icons.search,
                color: AppColors.secondary,
              ),

              filled: true,
              fillColor: AppColors.muted,

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),

                borderSide: const BorderSide(
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        circleButton(
          Icons.tune,

              () {
            showMessage('Filters are coming soon');
          },

          tooltip: 'Filters',
        ),
      ],
    );
  }

  // ---------------- Reusable Circular Button ----------------

  Widget circleButton(
      IconData icon,
      VoidCallback onTap, {
        required String tooltip,
        bool showBadge = false,
      }) {
    return Stack(
      children: [
        Container(
          width: 52,
          height: 52,

          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,

            border: Border.all(
              color: AppColors.border,
            ),
          ),

          child: IconButton(
            tooltip: tooltip,
            onPressed: onTap,

            icon: Icon(
              icon,
              color: AppColors.text,
            ),
          ),
        ),

        if (showBadge)
          const Positioned(
            top: 12,
            right: 13,

            child: IgnorePointer(
              child: CircleAvatar(
                radius: 4,
                backgroundColor: AppColors.danger,
              ),
            ),
          ),
      ],
    );
  }

  // ---------------- Face Scan Banner ----------------

  Widget faceScanBanner() {
    return GestureDetector(
      onTap: () {
        showMessage('Face scan is coming soon');
      },

      child: Container(
        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: AppColors.banner,
          borderRadius: BorderRadius.circular(16),
        ),

        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),

              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),

              child: const Icon(
                Icons.face_retouching_natural,
                color: AppColors.text,
              ),
            ),

            const SizedBox(width: 14),

            const Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [
                  Text(
                    'Not sure what suits you?',

                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(
                    'Try a private face scan',

                    style: TextStyle(
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right,
              color: AppColors.text,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- Shop List ----------------

  Widget shopList() {
    final query =
    searchController.text.trim().toLowerCase();

    final filtered = shops.where((shop) {
      return shop.name.toLowerCase().contains(query) ||
          shop.address.toLowerCase().contains(query);
    }).toList();

    if (filtered.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),

        child: Center(
          child: Text('No shops found'),
        ),
      );
    }

    return Column(
      children: [
        for (final shop in filtered)
          ShopCard(
            shop: shop,

            onTap: () {
              showMessage(
                '${shop.name} details are coming soon',
              );
            },

            onFavouriteTap: () {
              toggleFavourite(shop);
            },
          ),
      ],
    );
  }
}

// ======================================================
// Temporary Shop Data
// ======================================================

List<ShopModel> demoShops() {
  return [
    ShopModel(
      placeId: '1',
      name: 'North & Co.',
      address: 'Camden High Street',
      latitude: 51.5392,
      longitude: -0.1426,
      imageUrl: AppImages.placeholder,
      rating: 4.9,
      reviewCount: 128,
      startingPrice: 18,
      crowdLevel: 'Quiet',
      nextSlot: '10:30 next',
    ),

    ShopModel(
      placeId: '2',
      name: 'The Good Chair',
      address: 'Kentish Town',
      latitude: 51.5502,
      longitude: -0.1405,
      imageUrl: AppImages.placeholder,
      rating: 4.8,
      reviewCount: 94,
      startingPrice: 16,
      crowdLevel: 'Quiet',
      nextSlot: '11:15 next',
    ),

    ShopModel(
      placeId: '3',
      name: 'Rook Barbering',
      address: 'Mornington Crescent',
      latitude: 51.5342,
      longitude: -0.1387,
      imageUrl: AppImages.placeholder,
      rating: 4.7,
      reviewCount: 76,
    ),
  ];
}