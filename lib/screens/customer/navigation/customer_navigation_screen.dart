import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../model/shared/user_model.dart';
import '../../authentication/login_screen.dart';
import '../../../utils/customer/customer_location.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../viewmodel/customer/notifications/customer_notification_view_model.dart';
import '../../../utils/customer/notifications/customer_notification_service.dart';
import '../../../utils/customer/notifications/customer_notification_navigation.dart';
import '../../../viewmodel/shared/shop_view_model.dart';
import '../../../viewmodel/shared/user_view_model.dart';
import '../../../widgets/customer/navigation_and_layout/customer_custom_bottom_navbar.dart';
import '../../../model/customer/map/customer_map_search_result.dart';
import '../discover/customer_discover_tab_screen.dart';
import '../../../widgets/customer/profile/customer_password_dialog.dart';
import '../../../widgets/customer/profile/customer_workspace_switcher.dart';
import '../../../widgets/shared/app_message.dart';
import '../booking/customer_appointments_screen.dart';
import '../barber_details_and_photo/customer_barber_details_screen.dart';
import '../booking/customer_booking_screen.dart';
import '../profile/customer_edit_profile_screen.dart';
import '../discover/customer_favourites_screen.dart';
import '../map/customer_map_screen.dart';
import '../profile/customer_profile_screen.dart';
import '../../../constants/customer/profile/customer_profile_constants.dart';

// Keep each customer tab alive after its first visit.
class CustomerNavigationScreen extends StatefulWidget {
  const CustomerNavigationScreen({super.key, required this.customerHome});

  final Widget customerHome;

  @override
  State<CustomerNavigationScreen> createState() => _CustomerNavigationState();
}

class _CustomerNavigationState extends State<CustomerNavigationScreen>
    with WidgetsBindingObserver {
  late final CustomerDiscoverViewModel discover;
  late final CustomerNotificationViewModel notifications;
  bool openingNotification = false;
  Timer? _discoveryClock;
  bool showFavourites = false;
  final discoverRefreshKey = GlobalKey<RefreshIndicatorState>();
  final editProfileKey = GlobalKey<EditProfileScreenState>();

  int selectedIndex = 0;
  // Open each tab only on its first visit, then keep its state alive.
  final Set<int> visitedTabs = {0};
  int mapSearchVersion = 0;
  CustomerMapSearchResult? initialMapSearch;

  bool isEditingProfile = false;
  bool isSavingProfile = false;
  bool switchingWorkspace = false;
  bool signingOut = false;

  @override
  void initState() {
    super.initState();
    discover = context.read<CustomerDiscoverViewModel>();
    notifications = context.read<CustomerNotificationViewModel>();
    NotificationService.opened.addListener(openDeviceNotification);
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
    NotificationService.opened.removeListener(openDeviceNotification);
    discover.onMessage = null;
    super.dispose();
  }

  // Only reset the map when the customer picks a new area.
  void setMapSearch(CustomerMapSearchResult? result, {bool open = false}) {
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

  Future<void> openWorkspaceSwitcher() async {
    if (switchingWorkspace) return;
    await switchCustomerWorkspace(context, widget.customerHome, (busy) {
      if (mounted) setState(() => switchingWorkspace = busy);
    });
  }

  // Keep the loading screen visible until the login page is ready.
  Future<void> signOutCustomer() async {
    final vm = context.read<UserViewModel>();
    if (signingOut || vm.loading) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
    setState(() => signingOut = true);

    final success = await vm.signOut();
    if (!mounted || !navigator.mounted) return;
    if (success) {
      navigator.pushAndRemoveUntil(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const LoginScreen(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
            (route) => false,
      );
    } else {
      setState(() => signingOut = false);
      showMessage(AppMessage.friendlyError(vm.error),
          title: 'Unable to sign out', type: MessageType.error);
    }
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
    if (photo != null && photo.lengthInBytes > customerProfilePhotoMaxBytes) {
      showMessage('Please choose a smaller profile photo.',
          title: 'Photo too large', type: MessageType.error);
      return;
    }

    setState(() => isSavingProfile = true);
    bool emailChangeRequested = false;
    try {
      if (edited.email.toLowerCase() != user.email.toLowerCase()) {
        final password = await askCurrentPassword(context);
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

  // A device alert uses the same booking page as the notification inbox.
  Future<void> openDeviceNotification() async {
    if (!mounted || openingNotification || !notifications.isCurrent) return;
    final data = NotificationService.readPayload(NotificationService.opened.value);
    if (data == null) return;
    if (data['uid'] != notifications.uid) {
      NotificationService.opened.value = null;
      return;
    }
    final id = data['appointmentId'];
    if (id is! String) return;
    final booking = notifications.appointment(id);
    if (booking == null) return; // Wait for the customer's own booking list.
    openingNotification = true;
    NotificationService.opened.value = null;
    try {
      final noticeId = data['noticeId'];
      if (noticeId is String) await notifications.markRead(noticeId);
      if (!mounted || !notifications.isCurrent) return;
      await openCustomerNotification(context, booking, review: data['review'] == true);
    } finally {
      openingNotification = false;
    }
  }

  // Use the already loaded booking history. No extra appointment query.
  void syncNotifications(UserModel user) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || discover.favouriteAccountId != user.id) return;
      await notifications.sync(user.id, discover.history,
          reminders: user.appointmentReminders, changes: user.bookingChanges);
      if (mounted) await openDeviceNotification();
    });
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

  // Each customer page has its own heading and keeps its safe area.
  Widget tabPage(Widget page, int index, int activePage) {
    final active = index == activePage;
    if (!active && !visitedTabs.contains(index)) {
      return SizedBox.shrink(key: ValueKey(index));
    }
    final isMap = index == 1;
    final editing = index == 5;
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
            child: page,
          ),
        ),
      ),
    );
  }

  // Main UI
  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    final shopViewModel = context.watch<ShopViewModel>(); // rebuild when published shops load
    context.watch<CustomerDiscoverViewModel>();
    discover.scheduleRatingSync();
    if (signingOut) {
      return const PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primary,
              ),
            ),
          ),
        ),
      );
    }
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
              await signOutCustomer();
            },
            child: const Text('Return to sign in'),
          ),
        ),
      );
    }

    syncNotifications(user);

    final isFavouritesPage = selectedIndex == 0 && showFavourites;
    // Favourites and Edit Profile are temporary pages, separate from the
    // four main tabs, so opening them does not discard the main pages.
    var activePage = selectedIndex;
    if (isFavouritesPage) activePage = 4;
    if (isEditingProfile) activePage = 5;

    final pages = <Widget>[
      // Discover
      CustomerDiscoverTabScreen(
        refreshKey: discoverRefreshKey,
        onFavourites: openFavourites,
        onOpen: openShopDetails,
        onHeart: toggleFavourite,
        onLocation: (result) => setMapSearch(result),
        onMap: (result) {
          if (result == null) {
            changeTab(1);
          } else {
            setMapSearch(result, open: true);
          }
        },
      ),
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
        onSwitchWorkspace: openWorkspaceSwitcher,
        onSignOut: signOutCustomer,
      ),
      // Mount temporary pages only while they are open.
      if (isFavouritesPage)
        CustomerFavouritesScreen(
          shops: discover.favouriteShops,
          savedCount: discover.favouriteIds.length,
          loading: discover.favouritesLoading || discover.shopDataLoading,
          error: discover.shopDataError,
          shopError: shopViewModel.error,
          refreshing: shopViewModel.loading,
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
                tabPage(pages[index], index, activePage),
            ],
          ),
        ),
      ),
    );
  }
}
