import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../model/shared/shop_model.dart';
import '../../model/shared/user_model.dart';
import '../../repo/customer/customer_workspace_check.dart';
import '../../screens/admin_home_screen.dart';
import '../../screens/authentication/login_screen.dart';
import '../../screens/barber_home_screen.dart';
import '../../utils/customer/customer_location.dart';
import '../../utils/shared/app_validators.dart';
import '../../viewmodel/customer/customer_discover_view_model.dart';
import '../../viewmodel/registration_review_view_model.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../widgets/customer/customer_custom_appbar.dart';
import '../../widgets/customer/customer_custom_bottom_navbar.dart';
import '../../widgets/customer/customer_map_search_sheet.dart';
import '../../widgets/customer/customer_workplace_signin_sheet.dart';
import '../../widgets/shared/app_message.dart';
import 'customer_appointments_screen.dart';
import 'customer_barber_details_screen.dart';
import 'customer_booking_screen.dart';
import 'customer_edit_profile_screen.dart';
import 'customer_favourites_screen.dart';
import 'customer_map_screen.dart';
import 'customer_profile_screen.dart';

// Keep each customer tab alive after its first visit.
class CustomerNavigationScreen extends StatefulWidget {
  const CustomerNavigationScreen({
    super.key, required this.discoverBuilder, required this.customerHome,
  });

  final Widget Function(CustomerNavigationState) discoverBuilder;
  final WidgetBuilder customerHome;

  @override
  CustomerNavigationState createState() => CustomerNavigationState();
}

class CustomerNavigationState extends State<CustomerNavigationScreen>
    with WidgetsBindingObserver {
  late final CustomerDiscoverViewModel discover;
  Timer? _discoveryClock;
  bool showFavourites = false;
  final discoverRefreshKey = GlobalKey<RefreshIndicatorState>();
  final editProfileKey = GlobalKey<EditProfileScreenState>();

  int selectedIndex = 0;
  // Open each tab only on its first visit, then keep its state alive.
  final Set<int> visitedTabs = {0};
  int mapSearchVersion = 0;
  MapSearchResult? initialMapSearch;

  bool isEditingProfile = false;
  bool isSavingProfile = false;
  bool switchingWorkspace = false;

  @override
  void initState() {
    super.initState();
    discover = context.read<CustomerDiscoverViewModel>();
    discover.onMessage = (message) {
      if (mounted) showMessage(message);
    };
    WidgetsBinding.instance.addObserver(this);
    // Refresh time-sensitive appointment labels once a minute.
    _discoveryClock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) discover.loadDiscover();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = Provider.of<UserViewModel>(context);
    final uid = user.users == null ? null : user.userId;
    if (uid == discover.favouriteAccountId) return;
    discover.loadAccount(uid);
    selectedIndex = 0;
    visitedTabs.clear();
    visitedTabs.add(0);
    initialMapSearch = null;
    mapSearchVersion = 0;
    showFavourites = false;
    isEditingProfile = false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _discoveryClock?.cancel();
    discover.onMessage = null;
    super.dispose();
  }

  // Only reset the map when the customer picks a new area.
  void setMapSearch(MapSearchResult? result, {bool open = false}) {
    setState(() {
      initialMapSearch = result;
      mapSearchVersion++;
    });
    if (open) changeTab(1);
  }

  void onCustomerTabTap(int index) {
    if (context.read<UserViewModel>().loading || switchingWorkspace) return;
    changeTab(index);
    if (index != 0 || discover.initialLoading || context.read<ShopViewModel>().loading) return;

    // Let the Discover tab become visible before showing its refresh spinner.
    final uid = discover.favouriteAccountId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || selectedIndex != 0 || showFavourites ||
          switchingWorkspace || discover.favouriteAccountId != uid) {
        return;
      }
      discoverRefreshKey.currentState?.show();
    });
  }

  // Returning from Android location settings should retry automatically.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted &&
        discover.pin == null && !discover.locating && (discover.currentLocation == null || discover.usingLastKnownLocation)) {
      unawaited(discover.locateCustomer());
    }
  }
  // Show Message
  void showMessage(String message, {
    String title = 'KapalTime',
    MessageType type = MessageType.info,
  }) {
    AppMessage.show(context, title: title, message: message, type: type);
  }

  // Reuse the original workspace sheet with real Firebase sign-in.
  Future<void> openWorkspaceSwitcher() async {
    final vm = context.read<UserViewModel>();
    final shops = context.read<ShopViewModel>();
    final reviews = context.read<RegistrationReviewViewModel>();
    final navigator = Navigator.of(context);
    if (vm.loading || switchingWorkspace) return;
    FocusScope.of(context).unfocus();

    String? signedInRole;
    bool signedOut = false;

    await WorkspaceSignInSheet.show(
      context,
      initialRole: 'Customer',
      onSignIn: (role, email, password) async {
        if (!mounted || vm.loading) return 'Please try again shortly.';

        // Complete pending favourite writes before leaving the old account.
        if (!signedOut) {
          try {
            await WorkspaceCheck.verify(email, password, role.toLowerCase());
          } catch (error) {
            if (error.toString().contains('email-not-verified')) {
              return 'Verify the new email before switching. Your current account is still active.';
            }
            return AppMessage.friendlyError(error.toString(),
                fallback: 'Could not verify this workspace. Your current account is still active.');
          }
          if (!mounted) return 'Please reopen the workspace switcher.';
          await discover.favouriteWrites;
          if (!mounted || vm.loading) return 'Please try again shortly.';
          if (shops.loading || shops.saving || reviews.loading) {
            return 'Account data is still loading. Please try again shortly.';
          }

          // Cover the old profile while the accounts are changing.
          setState(() => switchingWorkspace = true);
          if (!await vm.signOut()) {
            if (mounted) setState(() => switchingWorkspace = false);
            return AppMessage.friendlyError(vm.error,
                fallback: 'Could not sign out. Please try again.');
          }
          signedOut = true;
          shops.clear();
          reviews.clear();
        }

        // The same ViewModel enforces verification, roles and approval.
        final targetRole = role.toLowerCase();
        final success = targetRole == 'admin'
            ? await vm.adminLogin(email, password)
            : await vm.login(email, password, role: targetRole);
        if (!success) {
          if ((vm.error ?? '').contains('email-not-verified')) {
            return 'Verify your email, then retry or return to Login.';
          }
          return 'The previous session ended. Retry or close to log in. '
              '${AppMessage.friendlyError(vm.error)}';
        }

        signedInRole = targetRole;
        return null;
      },
    );

    if (!mounted || !navigator.mounted || !signedOut) return;

    // Closing after a failed login must not reopen a signed-out profile.
    Widget home = const LoginScreen();
    Future<void> logout() async {
      if (await vm.signOut() && navigator.mounted) {
        shops.clear();
        reviews.clear();
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
        );
      }
    }

    if (signedInRole == 'customer') {
      home = widget.customerHome(context);
    } else if (signedInRole == 'barber') {
      home = BarberHomeScreen(onLogout: logout);
    } else if (signedInRole == 'admin') {
      home = AdminHomeScreen(onLogout: logout);
    }

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => home),
          (route) => false,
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
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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

  // Both profile edits and reminder settings keep the verified email.
  UserModel _profileData(UserModel user, {UserModel? edited, bool? reminders, bool? changes}) {
    final details = edited ?? user;
    return UserModel(
      id: user.id,
      firstName: details.firstName,
      lastName: details.lastName,
      contact: details.contact,
      email: user.email,
      address: details.address,
      profilePhoto: details.profilePhoto,
      profilePhotoUrl: details.profilePhotoUrl,
      appointmentReminders: reminders ?? user.appointmentReminders,
      bookingChanges: changes ?? user.bookingChanges,
      role: user.role,
      shopName: user.shopName,
    );
  }

  // Save Profile
  Future<void> saveProfile(UserModel edited) async {
    final userViewModel = context.read<UserViewModel>();
    final user = userViewModel.users;
    if (user == null || userViewModel.loading || isSavingProfile) return;
    if (user.id != edited.id) return;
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
      final model = _profileData(user, edited: edited);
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

    final model = _profileData(user, reminders: reminders, changes: changes);
    final success = await userViewModel.editProfile(user.id, model);
    if (!mounted) return;
    if (!success) {
      showMessage(AppMessage.friendlyError(userViewModel.error),
          title: 'Unable to save preferences', type: MessageType.error);
    }
  }

  void updateAppointmentReminders(bool value) {
    updatePreferences(reminders: value);
  }

  void updateBookingChanges(bool value) {
    updatePreferences(changes: value);
  }

  // Shop details and both carousels share the same favourite action.
  void toggleFavourite(ShopModel shop, {VoidCallback? onUndo}) {
    final userId = discover.favouriteAccountId;
    if (userId == null || discover.favouritesLoading) return;

    discover.toggleFavourite(shop);
    // Give feedback using the app's existing message style.
    final added = discover.favouriteIds.contains(shop.placeId);
    if (added) {
      showMessage(discover.favouritesReady ? '${shop.name} is now in your favourites.'
          : 'Saved for this session only.',
          title: 'Added to favourites', type: MessageType.success);
    } else {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.surface,
          content: Text('Removed ${shop.name} from favourites',
              style: const TextStyle(color: AppColors.danger)),
          action: SnackBarAction(
            label: 'Undo', textColor: AppColors.primary,
            onPressed: () {
              if (!mounted || discover.favouriteAccountId != userId ||
                  discover.favouriteIds.contains(shop.placeId)) {
                return;
              }
              toggleFavourite(shop);
              onUndo?.call();
            },
          ),
        ));
    }
  }

  // Open favourites inside Discover, keeping the bottom navbar visible.
  void openFavourites() {
    FocusScope.of(context).unfocus();
    setState(() => showFavourites = true);
    refreshFavouriteShops();
  }

  void closeFavourites() {
    setState(() => showFavourites = false);
  }

  Future<void> refreshFavouriteShops() async {
    await context.read<ShopViewModel>().loadShops();
  }

  // Shop Details
  void openShopDetails(ShopModel shop) {
    if (discover.favouritesLoading) return;
    shop.isFavourite = discover.favouriteIds.contains(shop.placeId);
    discover.rememberShop(shop);
    FocusScope.of(context).unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (details, redraw) => BarberDetailsScreen(
            shop: shop,
            onFavouriteTap: () => toggleFavourite(shop, onUndo: () {
              if (details.mounted) redraw(() {});
            }),
          ),
        ),
      ),
    );
  }

  // Start a booking with the exact shop selected on the map.
  void openMapBooking(ShopModel shop) {
    discover.rememberShop(shop);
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
      visitedTabs.add(index);
      selectedIndex = index;
      if (index != 1) initialMapSearch = null;
      showFavourites = false;
    });
  }

  // Keep each tab's original header and safe area, even when it is hidden.
  Widget tabPage(Widget page, {required int index, required bool active,
    bool isMap = false,
    bool editing = false}) {
    return TickerMode(
      key: ValueKey(index),
      enabled: active,
      child: ExcludeFocus(
        excluding: !active,
        // Hidden scroll views must not share the route's primary controller.
        child: PrimaryScrollController.none(
          child: SafeArea(
            top: !isMap,
            bottom: editing,
            child: Column(
              children: [
                if (!isMap && index != 0) const CustomAppBar(),
                Expanded(child: page),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Main UI
  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    context.watch<ShopViewModel>(); // rebuild when published shops load
    context.watch<CustomerDiscoverViewModel>();
    discover.scheduleRatingSync();
    if (switchingWorkspace) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: SizedBox.expand(),
      );
    }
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

    final isFavouritesPage = selectedIndex == 0 && showFavourites;
    // Favourites and Edit Profile are temporary pages, separate from the
    // four main tabs, so opening them does not discard the main pages.
    final activePage = isEditingProfile ? 5 : (isFavouritesPage ? 4 : selectedIndex);

    final pages = <Widget>[
      // Discover
      widget.discoverBuilder(this),
      // Map uses the same shop data as Discover.
      CustomerMapScreen(
        key: ValueKey(mapSearchVersion),
        // Keep all published locations on the map for panning and searching.
        shops: discover.searchableShops,
        initialSearch: initialMapSearch,
        isDemo: false,
        currentLocation: discover.deviceLocation,
        locating: discover.locating,
        locationMessage: discover.locationMessage,
        onLocate: discover.locateCustomer,
        onLocationSettings: discover.openLocationSettings,
        shopsLoading: discover.shopDataLoading,
        shopsError: discover.shopDataError,
        onRefreshShops: () => context.read<ShopViewModel>().loadShops(),
        onBack: () => changeTab(0),
        onBook: openMapBooking,
      ),
      // Customer appointments use the existing bottom navigation.
      CustomerAppointmentsScreen(
        onDiscover: () => changeTab(0),
        onNewBooking: () {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => const CustomerBookingScreen(),
          ));
        },
      ),
      // Customer Profile
      CustomerProfileScreen(
        user: user,
        onEditProfile: openEditProfile,
        onRemindersChanged: updateAppointmentReminders,
        onBookingChangesChanged: updateBookingChanges,
        onSwitchWorkspace: openWorkspaceSwitcher,
      ),
      // Mount temporary pages only while they are open.
      if (isFavouritesPage)
        CustomerFavouritesScreen(
          shops: discover.favouriteShops,
          savedCount: discover.favouriteIds.length,
          loading: discover.favouritesLoading || discover.shopDataLoading,
          error: discover.shopDataError,
          onBack: closeFavourites,
          onRefresh: refreshFavouriteShops,
          onShopTap: openShopDetails,
          onFavouriteTap: toggleFavourite,
          distanceLabel: (shop) => shopDistanceLabel(discover.currentLocation, shop),
        )
      else
        const SizedBox.shrink(),
      if (isEditingProfile)
        EditProfileScreen(
          key: editProfileKey,
          user: user,
          onBack: closeEditProfile,
          saving: isSavingProfile,
          onSave: saveProfile,
        )
      else
        const SizedBox.shrink(),
    ];

    return PopScope(
      canPop: !isEditingProfile && !isFavouritesPage && !userViewModel.loading,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || userViewModel.loading) return;
        if (isEditingProfile && !isSavingProfile) {
          editProfileKey.currentState?.confirmBack();
        } else if (isFavouritesPage && !isEditingProfile) {
          closeFavourites();
        }
      },
      child: Scaffold(
        // Allows content to appear behind the glass navbar
        extendBody: !isEditingProfile,
        resizeToAvoidBottomInset: true,
        backgroundColor:
        isEditingProfile || selectedIndex != 1
            ? AppColors.background
            : AppColors.surface,
        // Hide bottom navbar on Edit Profile
        bottomNavigationBar: isEditingProfile || MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : CustomBottomNav(
          currentIndex: selectedIndex,
          onTap: onCustomerTabTap,
        ),
        body: KeyedSubtree(
          // Never reuse a customer's tab state for a different account.
          key: ValueKey(user.id),
          child: IndexedStack(
            index: activePage,
            sizing: StackFit.expand,
            children: [
              for (var index = 0; index < pages.length; index++)
                if (index < 4 ? visitedTabs.contains(index) : index == activePage)
                  tabPage(
                    pages[index],
                    index: index,
                    active: index == activePage,
                    isMap: index == 1,
                    editing: index == 5,
                  )
                else
                  SizedBox.shrink(key: ValueKey(index)),
            ],
          ),
        ),
      ),
    );
  }
}