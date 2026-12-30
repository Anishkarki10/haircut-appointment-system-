import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/barber_schedule_model.dart';
import '../model/user_model.dart';
import '../viewmodel/barber_alerts_view_model.dart';
import '../viewmodel/barber_booking_view_model.dart';
import '../viewmodel/schedule_view_model.dart';
import '../viewmodel/shop_view_model.dart';
import '../viewmodel/theme_view_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/shared/app_message.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_switch.dart';
import '../widgets/barber_toast.dart';
import '../widgets/edit_shop_name_dialog.dart';
import 'barber_barbers_screen.dart';
import 'barber_booking_history_screen.dart';
import 'barber_earnings_screen.dart';
import 'barber_edit_profile_screen.dart';
import '../widgets/barber_sync_banner.dart';
import '../widgets/shared/review_widgets.dart';
import 'barber_shop_location_screen.dart';
import 'barber_shop_phone_screen.dart';
import 'barber_shop_photo_screen.dart';

class BarberProfileScreen extends StatefulWidget {
  const BarberProfileScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<BarberProfileScreen> createState() =>
      _BarberProfileScreenState();
}

class _BarberProfileScreenState extends State<BarberProfileScreen> {
  late UserModel profile;

  List<String> get _tags => profile.specialties
      .split(',')
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();

  // Named barbers, or the usual team size if none are named yet.
  int get _barberCount {
    final schedule = context.watch<ScheduleViewModel>().schedule;
    if (schedule == null) return 1;
    return schedule.hasNamedBarbers ? schedule.barbers.length : schedule.teamSize;
  }

  String get _title =>
      profile.title.isEmpty ? 'Salon owner' : profile.title;

  bool get _onMap =>
      context.watch<ShopViewModel>().myShop != null;

  // Each part of a complete profile, with where to fix it.
  List<(bool, String, VoidCallback)> get _healthItems {
    final shop = context.watch<ShopViewModel>().myShop;
    return [
      (profile.name.isNotEmpty, 'Add your name', _edit),
      (profile.title.isNotEmpty, 'Add a title, e.g. Senior barber', _edit),
      (profile.about.isNotEmpty, 'Tell customers about your work', _edit),
      (_tags.isNotEmpty, 'Add your specialties', _edit),
      (shop?.shopPhoto != null, 'Add a salon photo', _openShopPhoto),
      (shop != null, 'Pin your salon on the map', _openLocation),
    ];
  }

  double get _healthScore {
    final items = _healthItems;
    return items.where((i) => i.$1).length / items.length;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final id = context.read<UserViewModel>().users?.id;

      if (id != null) {
        context.read<ShopViewModel>().loadMyShop(id);
      }
    });
  }

  // US75: Open the edit shop name dialog.
  Future<void> _editShopName() async {
    final shopVM = context.read<ShopViewModel>();
    final userVM = context.read<UserViewModel>();

    if (shopVM.saving || userVM.loading) return;

    final barberId = profile.id;

    final newName = await showDialog<String>(
      context: context,
      builder: (_) => EditShopNameDialog(
        currentName: profile.shopName,
      ),
    );

    if (!mounted || newName == null) return;

    if (shopVM.saving ||
        userVM.loading ||
        userVM.users?.id != barberId) {
      return;
    }

    final success = await shopVM.updateShopName(
      barberId,
      newName,
    );

    if (!mounted || userVM.users?.id != barberId) return;

    if (success) {
      final updated = userVM.applySavedShopName(
        barberId,
        newName,
      );

      if (!updated) {
        showBarberToast(
          context,
          'Shop name saved. Please refresh your profile.',
        );
        return;
      }

      if (shopVM.error != null) {
        showBarberToast(
          context,
          'Shop name saved, but shop details could not refresh.',
        );
        return;
      }

      showBarberToast(
        context,
        'Shop name updated successfully',
      );
    } else {
      showBarberToast(
        context,
        AppMessage.friendlyError(shopVM.error),
      );
    }
  }

  Future<void> _openLocation() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BarberShopLocationScreen(
          barber: profile,
        ),
      ),
    );

    if (saved == true && mounted) {
      showBarberToast(context, 'Salon location saved');
    }
  }

  // US96: the phone customers can call. Only a salon on the map has a listing.
  Future<void> _openPhone() async {
    if (context.read<ShopViewModel>().myShop == null) {
      showBarberToast(context, 'Add your salon to the map first');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BarberShopPhoneScreen(barber: profile)),
    );
  }

  Future<void> _openBarbers() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BarberBarbersScreen()),
    );
  }

  String _barbersSubtitle(BarberScheduleModel? schedule) {
    final barbers = schedule?.barbers ?? const <SalonBarber>[];
    if (barbers.isEmpty) return 'Add your barbers so customers can choose one.';
    final names = barbers.map((b) => b.name).toList();
    return names.length <= 3 ? names.join(', ') : '${names.take(3).join(', ')} +${names.length - 3}';
  }

  Future<void> _openShopPhoto() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const BarberShopPhotoScreen(),
      ),
    );

    if (!mounted) return;

    final id = context.read<UserViewModel>().users?.id;

    if (id != null) {
      await context.read<ShopViewModel>().loadMyShop(id);
    }
  }

  Future<void> _syncListing(UserModel updated) async {
    final ok = await context
        .read<ShopViewModel>()
        .syncProfile(updated);

    if (!ok && mounted) {
      showBarberToast(
        context,
        'Profile saved, but your map listing did not update',
      );
    }
  }

  String get _initials {
    final parts = profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '?';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _edit() async {
    if (context.read<ShopViewModel>().saving) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BarberEditProfileScreen(
          profile: profile,
        ),
      ),
    );

    if (saved == true && mounted) {
      showBarberToast(context, 'Profile updated');

      final updated = context.read<UserViewModel>().users;

      if (updated != null) {
        await _syncListing(updated);
      }
    }
  }

  Future<void> _toggleAccepting() async {
    final vm = context.read<UserViewModel>();

    if (vm.loading ||
        context.read<ShopViewModel>().saving) {
      return;
    }

    final ok = await vm.editProfile(
      profile.id,
      profile.copyWith(
        acceptingClients: !profile.acceptingClients,
      ),
    );

    if (!mounted) return;

    if (!ok) {
      showBarberToast(
        context,
        AppMessage.friendlyError(vm.error),
      );
      return;
    }

    final updated = vm.users;

    if (updated != null) {
      await _syncListing(updated);
    }
  }

  Future<void> _logout() async {
    if (context.read<ShopViewModel>().saving) {
      showBarberToast(
        context,
        'Please wait for your shop update to finish',
      );
      return;
    }

    final yes = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.fromLTRB(21, 25, 21, 18),
        decoration: BoxDecoration(
          color: BarberColors.surface,
          borderRadius: BorderRadius.circular(23),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFFF9E5E3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout,
                  color: BarberColors.red,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const BarberHeading(
              center: true,
              title: 'Log out?',
              copy: 'You can sign back in with your account ID.',
            ),
            BarberButton(
              label: 'Log out',
              variant: BarberButtonVariant.danger,
              expand: true,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 5),
            BarberButton(
              label: 'Stay signed in',
              variant: BarberButtonVariant.quiet,
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ),
    );

    if (yes != true || !mounted) return;
    if (context.read<ShopViewModel>().saving) return;

    context.read<ShopViewModel>().clear();
    context.read<ScheduleViewModel>().clear();
    context.read<BarberBookingViewModel>().clear();
    context.read<BarberAlertsViewModel>().clear();

    widget.onLogout?.call();
  }

  // ---------------- Profile card ----------------

  // Photo, name and salon name with an Edit button, like the customer profile.
  Widget _profileCard() {
    final busy = context.watch<ShopViewModel>().saving || context.watch<UserViewModel>().loading;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      decoration: BoxDecoration(
        color: BarberColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BarberColors.line),
      ),
      child: Row(
        children: [
          _avatar(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: barberText(16, weight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(_title, style: barberText(12, color: BarberColors.muted)),
                // US75: the salon name, with its own edit button.
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        profile.shopName.isEmpty ? 'Set shop name' : profile.shopName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: barberText(12.5, weight: FontWeight.w600, color: BarberColors.green),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit shop name',
                      onPressed: busy ? null : _editShopName,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.edit_outlined, size: 16, color: BarberColors.green),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: busy ? null : _edit,
            style: TextButton.styleFrom(
              foregroundColor: BarberColors.green,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text('Edit', style: barberText(15, weight: FontWeight.w600, color: BarberColors.green)),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    return CircleAvatar(
      radius: 27,
      backgroundColor: BarberColors.mint,
      foregroundImage: profile.profilePhoto == null ? null : MemoryImage(profile.profilePhoto!),
      child: Text(_initials, style: barberText(14, weight: FontWeight.w700, color: BarberColors.green)),
    );
  }

  // A clear on/off switch instead of a small chip you had to know to tap.
  Widget _acceptingCard() {
    final on = profile.acceptingClients;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
      decoration: BoxDecoration(
        color: on ? BarberColors.mint.withValues(alpha: 0.5) : BarberColors.soft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: on ? BarberColors.green : BarberColors.muted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(on ? 'Accepting new clients' : 'Not accepting new clients',
                    style: barberText(14, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(on ? 'Customers can find and book you.' : 'New customers cannot book you right now.',
                    style: barberText(12, color: BarberColors.muted)),
              ],
            ),
          ),
          Semantics(
            label: 'Accepting new clients',
            child: BarberSwitch(value: on, onChanged: (_) => _toggleAccepting()),
          ),
        ],
      ),
    );
  }

  // ---------------- Cards ----------------

  Widget _card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding,
      decoration: BoxDecoration(
        color: BarberColors.surface,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  Widget _stats() {
    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: barberText(
              17,
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: barberText(
              11.5,
              color: BarberColors.muted,
            ),
          ),
        ],
      ),
    );

    final divider = SizedBox(
      height: 34,
      child: VerticalDivider(
        width: 1,
        color: BarberColors.line,
      ),
    );

    return ShopReviewBuilder(
      barberId: profile.id,
      builder: (context, snapshot, retry) {
        final feed = snapshot.hasError ? null : snapshot.data;

        final ready =
            feed != null && (!feed.isCached || feed.count > 0);

        return _card(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Row(
                children: [
                  stat(
                    feed != null && ready && feed.count > 0
                        ? feed.average.toStringAsFixed(1)
                        : '–',
                    'rating',
                  ),
                  divider,
                  stat(
                    feed != null && ready
                        ? '${feed.count}'
                        : '–',
                    'reviews',
                  ),
                  divider,
                  stat('$_barberCount', _barberCount == 1 ? 'barber' : 'barbers'),
                ],
              ),
              if (snapshot.hasError)
                TextButton(
                  onPressed: retry,
                  style: TextButton.styleFrom(foregroundColor: BarberColors.green),
                  child: const Text('Retry ratings'),
                )
              else if (feed?.isCached == true)
                Text(
                  'Showing saved ratings',
                  style: barberText(
                    11,
                    color: BarberColors.muted,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _pill(
      String label, {
        double size = 11.5,
      }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: BarberColors.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: barberText(
          size,
          weight: FontWeight.w700,
          color: BarberColors.greenDark,
        ),
      ),
    );
  }

  Widget _about() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading('About your work', trailing: _pill('Public', size: 11)),
        const SizedBox(height: 8),
        Text(
          profile.about.isNotEmpty
              ? profile.about
              : 'Tell customers about your style. Tap Edit at the top to add it.',
          style: barberText(13, color: BarberColors.muted, height: 1.5),
        ),
        if (_tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final t in _tags) _pill(t)]),
        ],
      ],
    );
  }

  // Section title and plain rows, the same format as the customer profile.
  Widget _sectionHeading(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(title, style: barberText(18, weight: FontWeight.w700, spacing: -0.4))),
          ?trailing,
        ],
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    bool danger = false,
  }) {
    final color = danger ? BarberColors.red : BarberColors.ink;
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                Icon(icon, size: 21, color: danger ? BarberColors.red : BarberColors.green),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: barberText(14, weight: FontWeight.w600, color: color)),
                      const SizedBox(height: 4),
                      Text(subtitle, style: barberText(12, color: BarberColors.muted, height: 1.4)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, size: 20, color: color),
              ],
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: BarberColors.line),
      ],
    );
  }

  // US107: switch the whole app between light and dark.
  Widget _darkModeRow() {
    final themeVm = context.watch<ThemeViewModel?>();
    // Screen tests may not provide the theme view model.
    if (themeVm == null) return const SizedBox.shrink();
    final on = themeVm.isDarkMode;

    Future<void> toggle(bool value) async {
      if (themeVm.saving) return;
      final ok = await themeVm.setDarkMode(value);
      if (!mounted || ok) return;
      showBarberToast(context, 'Could not change the look. Try again.');
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              Icon(on ? Icons.dark_mode_outlined : Icons.light_mode_outlined, size: 21, color: BarberColors.green),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dark mode', style: barberText(14, weight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Easier on the eyes at night.', style: barberText(12, color: BarberColors.muted, height: 1.4)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                label: 'Dark mode',
                child: BarberSwitch(value: on, onChanged: toggle),
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: BarberColors.line),
      ],
    );
  }

  // Only shown until the profile is complete, listing what is still missing.
  Widget _profileHealth() {
    final missing = _healthItems.where((i) => !i.$1).toList();
    if (missing.isEmpty) return const SizedBox.shrink();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Finish your profile', style: barberText(16, weight: FontWeight.w700))),
              Text('${(_healthScore * 100).round()}%',
                  style: barberText(12.5, weight: FontWeight.w700, color: BarberColors.green)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _healthScore,
              minHeight: 5,
              backgroundColor: BarberColors.soft,
              valueColor: AlwaysStoppedAnimation(BarberColors.green),
            ),
          ),
          const SizedBox(height: 6),
          for (final item in missing)
            InkWell(
              onTap: item.$3,
              borderRadius: BorderRadius.circular(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    Icon(Icons.radio_button_unchecked, size: 18, color: BarberColors.muted),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item.$2, style: barberText(13.5))),
                    Icon(Icons.chevron_right_rounded, size: 20, color: BarberColors.muted),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserViewModel>().users;

    if (user == null) {
      return Scaffold(
        backgroundColor: BarberColors.paper,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Your profile could not be loaded.',
                  style: barberText(
                    15,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                BarberButton(
                  label: 'Log out',
                  variant: BarberButtonVariant.quiet,
                  onPressed: _logout,
                ),
              ],
            ),
          ),
        ),
      );
    }

    profile = user;

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 26, 18, 32),
          children: [
            const BarberHeading(eyebrow: 'SALON', title: 'Your profile'),
            _profileCard(),
            _acceptingCard(),
            const SizedBox(height: 12),
            const BarberSyncBanner(),
            _stats(),
            _profileHealth(),
            _sectionHeading('Your salon'),
            _row(
              icon: Icons.photo_camera_outlined,
              title: 'Salon photos',
              subtitle: 'The photos customers see on Discover and your page.',
              onTap: _openShopPhoto,
            ),
            _row(
              icon: Icons.location_on_outlined,
              title: _onMap ? 'Salon location' : 'Add your salon to the map',
              subtitle: _onMap
                  ? context.watch<ShopViewModel>().myShop!.address
                  : 'Customers can only find you once your pin is set.',
              onTap: _openLocation,
            ),
            _row(
              icon: Icons.call_outlined,
              title: 'Salon phone',
              subtitle: !_onMap
                  ? 'Add your salon to the map first.'
                  : context.watch<ShopViewModel>().myShop!.phone.isEmpty
                      ? 'Not shown. Add a number customers can call.'
                      : context.watch<ShopViewModel>().myShop!.phoneLabel,
              onTap: _openPhone,
            ),
            // Named barbers customers can choose from.
            _row(
              icon: Icons.groups_outlined,
              title: 'Barbers',
              subtitle: _barbersSubtitle(context.watch<ScheduleViewModel>().schedule),
              onTap: _openBarbers,
            ),
            // US99: earned today, this week and this month.
            _row(
              icon: Icons.payments_outlined,
              title: 'Earnings',
              subtitle: 'What you earned today, this week and this month.',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => BarberEarningsScreen(barberId: profile.id),
              )),
            ),
            // US98: past bookings, newest first.
            _row(
              icon: Icons.history,
              title: 'Booking history',
              subtitle: 'Finished, missed and cancelled bookings.',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => BarberBookingHistoryScreen(barberId: profile.id),
              )),
            ),
            _row(
              icon: Icons.visibility_outlined,
              title: 'Preview as customer',
              subtitle: 'See how your profile appears in search.',
              onTap: () => showBarberToast(context, 'Customer preview coming soon'),
            ),
            _about(),
            _sectionHeading('Customer reviews'),
            const SizedBox(height: 8),
            ShopReviewsSection(barberId: profile.id),
            _sectionHeading('Account'),
            _darkModeRow(),
            _row(
              icon: Icons.logout_rounded,
              title: 'Log out',
              subtitle: 'Sign out of your salon owner account.',
              onTap: _logout,
              danger: true,
            ),
          ],
        ),
      ),
    );
  }
}