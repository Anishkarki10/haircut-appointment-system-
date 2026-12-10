// Main customer tabs, shop search and profile navigation.
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../model/user_model.dart';
import '../viewmodel/shop_view_model.dart';
import '../viewmodel/user_view_model.dart';

import '../constants/app_colors.dart';
import '../utils/app_validators.dart';
import '../widgets/app_message.dart';
import '../utils/customer_location.dart';

import '../widgets/custom_appbar.dart';
import '../widgets/custom_bottom_navbar.dart';
import '../widgets/shop_card.dart';
import '../widgets/shop_model.dart';
import '../widgets/shop_filter_sheet.dart';
import '../widgets/workplace_signin_sheet.dart';

import 'edit_profile_screen.dart';
import 'customer_profile_screen.dart';
import 'customer_map_screen.dart';
import 'customer_booking_screen.dart';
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

  bool isEditingProfile = false;
  bool isSavingProfile = false;

  // Both tabs share the same device location and published shops.
  LatLng? currentLocation;
  bool locating = false;
  bool browseAll = false;
  String? locationMessage;
  ShopFilters filters = const ShopFilters();

  // Never substitute sample shops when the database is empty or fails.
  List<ShopModel> get publishedShops => context.read<ShopViewModel>()
      .shops.where(hasShopLocation).toList();

  // Sort by distance before applying the customer's chosen filters.
  List<ShopModel> get shops {
    final location = currentLocation;
    final results = publishedShops;
    if (location == null) return results;
    if (!browseAll) {
      results.removeWhere((shop) => shopDistanceKm(location, shop)! > nearbyRadiusKm);
    }
    results.sort((a, b) => shopDistanceKm(location, a)!
        .compareTo(shopDistanceKm(location, b)!));
    return results;
  }

  List<ShopModel> get filteredShops => filters.apply(shops, searchController.text);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ShopViewModel>().loadShops();
      locateCustomer();
    });
  }

  // Ask permission once on entry; the location button can refresh it later.
  Future<LatLng?> locateCustomer() async {
    if (locating) return currentLocation;
    setState(() {
      locating = true;
      locationMessage = null;
    });
    try {
      final location = await requestCustomerLocation();
      if (!mounted) return null;
      setState(() {
        if (currentLocation == null) browseAll = false;
        currentLocation = location;
      });
      return location;
    } catch (error) {
      if (!mounted) return null;
      setState(() {
        currentLocation = null;
        locationMessage = error is StateError
            ? error.message.toString()
            : 'Could not get your location. Check GPS and try again.';
      });
      return null;
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  // Only open device settings when the customer chooses to do so.
  Future<void> openLocationSettings() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  // Shop Filters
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

  // Show Message
  void showMessage(String message, {
    String title = 'KapalTime',
    MessageType type = MessageType.info,
  }) {
    AppMessage.show(context, title: title, message: message, type: type);
  }

  // Workspace Switching
  Future<void> openWorkspaceSwitcher() async {
    if (context.read<UserViewModel>().loading) return;
    FocusScope.of(context).unfocus();
    // Use the shared workspace sheet.
    await WorkspaceSignInSheet.show(
      context,
      initialRole: 'Customer',
      onSuccess: (role, idOrEmail, password) {
        if (!mounted) return;
        if (role == 'Customer') {
          showMessage('Use Sign out to sign in with a different customer account.');
        } else {
          showMessage('$role authentication is not connected yet.');
        }
      },
    );
  }

  // Profile Navigation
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

  // Save Profile
  Future<void> saveProfile(UserModel edited) async {
    final userViewModel = context.read<UserViewModel>();
    final user = userViewModel.users;
    if (user == null || userViewModel.loading || isSavingProfile) return;
    final photo = edited.profilePhoto;
    if (photo != null && photo.lengthInBytes > 384 * 1024) {
      showMessage('Please choose a smaller profile photo.',
          title: 'Photo too large', type: MessageType.error);
      return;
    }

    setState(() => isSavingProfile = true);
    bool emailChangeRequested = false;
    try {
      if (edited.email.toLowerCase() != user.email.toLowerCase()) {
        final password = await askCurrentPassword();
        if (!mounted || password == null) return;
        final success = await userViewModel.requestEmailChange(
          user.id, edited.email, password,
        );
        if (!mounted) return;
        if (!success) {
          showMessage(AppMessage.friendlyError(userViewModel.error, currentPassword: true),
              title: 'Unable to change email', type: MessageType.error);
          return;
        }
        emailChangeRequested = true;
      }
      // Keep the current email until the new one is verified.
      final model = UserModel(
        id: user.id,
        firstName: edited.firstName,
        lastName: edited.lastName,
        contact: edited.contact,
        email: user.email,
        address: edited.address,
        profilePhoto: photo,
        appointmentReminders: user.appointmentReminders,
        bookingChanges: user.bookingChanges,
        // Keep the saved account role and shop details.
        role: user.role,
        shopName: user.shopName,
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

  // Notification Actions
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
      role: user.role,
      shopName: user.shopName,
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

  // Favourite Action
  void toggleFavourite(ShopModel shop) {
    setState(() {
      shop.isFavourite = !shop.isFavourite;
    });
  }

  // Shop Details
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

  // Start a booking with the exact shop selected on the map.
  void openMapBooking(ShopModel shop) {
    FocusScope.of(context).unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerBookingScreen(
          shop: shop,
          isDemo: false,
        ),
      ),
    );
  }

  // Bottom Navigation
  void changeTab(int index) {
    if (context.read<UserViewModel>().loading) return;
    FocusScope.of(context).unfocus();

    setState(() {
      selectedIndex = index;
    });
  }

  // Main UI
  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    context.watch<ShopViewModel>(); // rebuild when published shops load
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

    // Only the map needs to extend behind the top system bar.
    final isMapPage = selectedIndex == 1 && !isEditingProfile;

    final pages = [
      // Discover
      Builder(
        builder: (context) => discoverPage(context),
      ),
      // Map uses the same shop data as Discover.
      CustomerMapScreen(
        // Keep all published locations on the map for panning and searching.
        shops: filters.apply(publishedShops, ''),
        isDemo: false,
        currentLocation: currentLocation,
        locating: locating,
        locationMessage: locationMessage,
        onLocate: locateCustomer,
        onLocationSettings: openLocationSettings,
        shopsLoading: context.watch<ShopViewModel>().loading,
        shopsError: context.watch<ShopViewModel>().error != null,
        onRefreshShops: () => context.read<ShopViewModel>().loadShops(),
        onBack: () => changeTab(0),
        onBook: openMapBooking,
      ),
      // Bookings - Temporary
      const Center(
        child: Text('Bookings'),
      ),
      // Customer Profile
      CustomerProfileScreen(
        user: user,
        onEditProfile: openEditProfile,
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
          // Let the map fill the top area. Other tabs keep their header.
          top: !isMapPage,
          // Floating navbar handles the bottom safe area
          bottom: isEditingProfile,
          child: Column(
            children: [
              // Keep the logo on every tab except the map.
              if (!isMapPage) const CustomAppBar(),
              // Current page
              Expanded(
                child: isEditingProfile
                    ? EditProfileScreen(
                  user: user,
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

  // Discover Page
  Widget discoverPage(BuildContext context) {
    final results = filteredShops;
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
                      currentLocation != null && !browseAll
                          ? 'NEAR YOUR LOCATION'
                          : 'EXPLORE BARBER SHOPS',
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
          // Show the location status and let the customer refresh it.
          locationPanel(),
          const SizedBox(height: 12),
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
              Text(
                currentLocation != null && !browseAll ? 'Nearby shops' : 'Available shops',
                style: const TextStyle(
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
                    '${results.length} ${results.length == 1 ? 'shop' : 'shops'} found',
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
          if (context.watch<ShopViewModel>().loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (context.watch<ShopViewModel>().error != null)
            Center(child: Column(children: [
              const Text('Could not load shops. Please try again.'),
              TextButton(onPressed: () => context.read<ShopViewModel>().loadShops(),
                  child: const Text('Retry')),
            ]))
          else
            shopList(results),
        ],
      ),
    );
  }

  // A small location card keeps the permission controls out of the search bar.
  Widget locationPanel() {
    final hasLocation = currentLocation != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.my_location_rounded, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(locating ? 'Finding your location…'
                : hasLocation ? 'Current location' : 'Location not available',
                style: const TextStyle(fontWeight: FontWeight.w600))),
            if (locating)
              const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else
              IconButton(tooltip: 'Refresh location', onPressed: locateCustomer,
                  icon: const Icon(Icons.refresh_rounded, color: AppColors.primary)),
          ]),
          if (hasLocation)
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(browseAll ? 'All published shops'
                  : 'Within ${nearbyRadiusKm.toInt()} km of you',
                  style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
              TextButton(onPressed: () => setState(() => browseAll = !browseAll),
                  child: Text(browseAll ? 'Nearby only' : 'Show all shops')),
            ])
          else if (locationMessage != null) ...[
            Text(locationMessage!, style: const TextStyle(fontSize: 12,
                color: AppColors.secondary)),
            TextButton(onPressed: openLocationSettings, child: const Text('Location settings')),
          ],
        ],
      ),
    );
  }

  // Search Bar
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

  // Reusable Circular Button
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

  // Face Scan Banner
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

  // Shop List
  Widget shopList(List<ShopModel> filtered) {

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
              Text(
                publishedShops.isEmpty
                    ? 'No barber shops have published a location yet.'
                    : shops.isEmpty && currentLocation != null && !browseAll
                    ? 'No published shops within ${nearbyRadiusKm.toInt()} km of you.'
                    : 'Try a different search or change your filters.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.secondary),
              ),
              if (publishedShops.isNotEmpty && shops.isEmpty && !browseAll && currentLocation != null)
                TextButton(onPressed: () => setState(() => browseAll = true),
                    child: const Text('Show all shops')),
              TextButton(onPressed: () => context.read<ShopViewModel>().loadShops(),
                  child: const Text('Refresh shops')),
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
            distanceLabel: shopDistanceLabel(currentLocation, shop),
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