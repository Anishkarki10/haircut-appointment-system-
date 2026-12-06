import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/user_model.dart';
import '../viewmodel/user_view_model.dart';

import '../constants/app_colors.dart';
import '../utils/app_validators.dart';
import '../widgets/app_message.dart';
import '../constants/app_images.dart';

import '../widgets/custom_appbar.dart';
import '../widgets/custom_bottom_navbar.dart';
import '../widgets/shop_card.dart';
import '../widgets/shop_model.dart';
import '../widgets/shop_filter_sheet.dart';
import '../widgets/workplace_signin_sheet.dart';

import 'edit_profile_screen.dart';
import 'customer_profile_screen.dart';
import 'login_screen.dart';
import '../barber_details_screen.dart';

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

  String areaName = 'Camden';
  bool isEditingProfile = false;
  bool isSavingProfile = false;

  // ---------------- Temporary Shop Data ----------------

  final List<ShopModel> shops = demoShops();
  ShopFilters filters = const ShopFilters();

  List<ShopModel> get filteredShops =>
      filters.apply(shops, searchController.text);

  // ---------------- Shop Filters ----------------

  Future<void> openFilters() async {
    FocusScope.of(context).unfocus();

    final result = await showModalBottomSheet<ShopFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShopFilterSheet(
        shops: shops,
        searchQuery: searchController.text,
        initialFilters: filters,
      ),
    );

    if (!mounted || result == null) return;
    setState(() => filters = result);
  }

  void clearFilters() {
    setState(() => filters = const ShopFilters());
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ---------------- Show Message ----------------

  void showMessage(String message, {
    String title = 'KapalTime',
    MessageType type = MessageType.info,
  }) {
    AppMessage.show(context, title: title, message: message, type: type);
  }

  // ---------------- Workspace Switching ----------------

  Future<void> openWorkspaceSwitcher() async {
    if (context.read<UserViewModel>().loading) return;
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => WorkspaceSignInSheet(
        initialRole: 'Customer',
        onSuccess: (role, idOrEmail, password) {
          if (!mounted) return;
          showMessage(role == 'Customer'
              ? 'Use Sign out to sign in with a different customer account.'
              : '$role authentication is not connected yet.');
        },
      ),
    );
  }

  // ---------------- Profile Navigation ----------------

  void openEditProfile() {
    if (context.read<UserViewModel>().loading) return;
    setState(() => isEditingProfile = true);
  }

  void closeEditProfile() {
    if (isSavingProfile || context.read<UserViewModel>().loading) return;
    FocusScope.of(context).unfocus();
    setState(() => isEditingProfile = false);
  }

  Future<String?> askCurrentPassword() {
    String password = '';
    final formKey = GlobalKey<FormState>();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Confirm your password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Enter your current password to change your email address.'),
              const SizedBox(height: 16),
              TextFormField(
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword,
                onChanged: (value) => password = value,
                validator: AppValidators.currentPassword,
                decoration: InputDecoration(
                  labelText: 'Current password',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary,
                foregroundColor: Colors.white),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, password);
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  // ---------------- Save Profile ----------------

  Future<void> saveProfile(
      String newFirstName,
      String newLastName,
      String newEmail,
      String newPhone,
      String newAddress,
      Uint8List? newProfilePhoto,
      ) async {
    final userViewModel = context.read<UserViewModel>();
    final user = userViewModel.users;
    if (user == null || userViewModel.loading || isSavingProfile) return;
    if (newProfilePhoto != null && newProfilePhoto.lengthInBytes > 384 * 1024) {
      showMessage('Please choose a smaller profile photo.',
          title: 'Photo too large', type: MessageType.error);
      return;
    }

    setState(() => isSavingProfile = true);
    bool emailChangeRequested = false;
    try {
      if (newEmail.toLowerCase() != user.email.toLowerCase()) {
        final password = await askCurrentPassword();
        if (!mounted || password == null) return;
        final success = await userViewModel.requestEmailChange(
          user.id, newEmail, password,
        );
        if (!mounted) return;
        if (!success) {
          showMessage(AppMessage.friendlyError(userViewModel.error, currentPassword: true),
              title: 'Unable to change email', type: MessageType.error);
          return;
        }
        emailChangeRequested = true;
      }

      final model = UserModel(
        id: user.id,
        firstName: newFirstName,
        lastName: newLastName,
        contact: newPhone,
        email: user.email,
        address: newAddress,
        profilePhoto: newProfilePhoto,
        appointmentReminders: user.appointmentReminders,
        bookingChanges: user.bookingChanges,
      );
      final success = await userViewModel.editProfile(user.id, model);
      if (!mounted) return;
      if (success) {
        setState(() {
          selectedIndex = 3;
          isEditingProfile = false;
        });
        showMessage(emailChangeRequested
            ? 'Profile saved. Verify your new email, then sign in again.'
            : 'Your changes have been saved.',
            title: 'Profile updated', type: MessageType.success);
      } else {
        final error = AppMessage.friendlyError(userViewModel.error);
        showMessage(emailChangeRequested
            ? '$error Email verification was requested separately.' : error,
            title: 'Unable to save profile', type: MessageType.error);
      }
    } finally {
      if (mounted) setState(() => isSavingProfile = false);
    }
  }

  // ---------------- Notification Actions ----------------

  Future<void> updatePreferences({bool? reminders, bool? changes}) async {
    final userViewModel = context.read<UserViewModel>();
    final user = userViewModel.users;
    if (user == null || userViewModel.loading || isSavingProfile) return;

    final model = UserModel(
      id: user.id,
      firstName: user.firstName,
      lastName: user.lastName,
      contact: user.contact,
      email: user.email,
      address: user.address,
      profilePhoto: user.profilePhoto,
      appointmentReminders: reminders ?? user.appointmentReminders,
      bookingChanges: changes ?? user.bookingChanges,
    );
    final success = await userViewModel.editProfile(user.id, model);
    if (!mounted) return;
    if (!success) showMessage(AppMessage.friendlyError(userViewModel.error),
        title: 'Unable to save preferences', type: MessageType.error);
  }

  void updateAppointmentReminders(bool value) {
    updatePreferences(reminders: value);
  }

  void updateBookingChanges(bool value) {
    updatePreferences(changes: value);
  }

  // ---------------- Favourite Action ----------------

  void toggleFavourite(ShopModel shop) {
    setState(() {
      shop.isFavourite = !shop.isFavourite;
    });
  }

  // ---------------- Shop Details ----------------

  void openShopDetails(ShopModel shop) {
    FocusScope.of(context).unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BarberDetailsScreen(
          shop: shop,
          onFavouriteTap: () {
            toggleFavourite(shop);
          },
        ),
      ),
    );
  }

  // ---------------- Bottom Navigation ----------------

  void changeTab(int index) {
    if (context.read<UserViewModel>().loading) return;
    FocusScope.of(context).unfocus();

    setState(() {
      selectedIndex = index;
    });
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    final user = userViewModel.users;
    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: userViewModel.loading
              ? const CircularProgressIndicator()
              : TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final success = await userViewModel.signOut();
              if (!mounted) return;
              if (success) {
                navigator.pushAndRemoveUntil(MaterialPageRoute(
                    builder: (_) => const LoginScreen()), (route) => false);
              } else {
                showMessage(AppMessage.friendlyError(userViewModel.error),
                    title: 'Unable to sign out', type: MessageType.error);
              }
            },
            child: const Text('Return to sign in'),
          ),
        ),
      );
    }

    final firstName = user.firstName;
    final lastName = user.lastName;
    final email = user.email;
    final phoneNumber = user.contact;
    final address = user.address;
    final profilePhoto = user.profilePhoto;
    final appointmentReminders = user.appointmentReminders;
    final bookingChanges = user.bookingChanges;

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
      canPop: !isEditingProfile && !userViewModel.loading,

      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && isEditingProfile && !isSavingProfile && !userViewModel.loading) {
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
                  saving: isSavingProfile,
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

          if (filters.activeCount > 0 ||
              searchController.text.trim().isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${filteredShops.length} ${filteredShops.length == 1 ? 'shop' : 'shops'} found',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                if (filters.activeCount > 0)
                  TextButton(
                    onPressed: clearFilters,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                    child: const Text('Clear filters'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],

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
          openFilters,
          tooltip: 'Filters',
          filterCount: filters.activeCount,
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
        int filterCount = 0,
      }) {
    return Stack(
      children: [
        Container(
          width: 52,
          height: 52,

          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filterCount > 0
                ? AppColors.primary.withValues(alpha: 0.08)
                : AppColors.surface,

            border: Border.all(
              color: filterCount > 0 ? AppColors.primary : AppColors.border,
            ),
          ),

          child: IconButton(
            tooltip: tooltip,
            onPressed: onTap,

            icon: Icon(
              icon,
              color: filterCount > 0 ? AppColors.primary : AppColors.text,
            ),
          ),
        ),

        if (filterCount > 0)
          Positioned(
            top: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$filterCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
    final filtered = filteredShops;

    if (filtered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.search_off, size: 34, color: AppColors.secondary),
              const SizedBox(height: 12),
              const Text(
                'No shops found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Try a different search or change your filters.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.secondary),
              ),
              if (filters.activeCount > 0 || searchController.text.trim().isNotEmpty)
                TextButton(
                  onPressed: () {
                    setState(() {
                      searchController.clear();
                      filters = const ShopFilters();
                    });
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                  child: const Text('Clear search and filters'),
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final shop in filtered)
          ShopCard(
            shop: shop,

            onTap: () {
              openShopDetails(shop);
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
