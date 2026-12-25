import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/barber_schedule_model.dart';
import '../model/shared/user_model.dart';
import '../viewmodel/barber_alerts_view_model.dart';
import '../viewmodel/barber_booking_view_model.dart';
import '../viewmodel/schedule_view_model.dart';
import '../viewmodel/shared/shop_view_model.dart';
import '../viewmodel/shared/user_view_model.dart';
import '../widgets/shared/app_message.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';
import '../widgets/edit_shop_name_dialog.dart';
import 'barber_barbers_screen.dart';
import 'barber_edit_profile_screen.dart';
import '../widgets/barber_sync_banner.dart';
import '../widgets/shared/review_widgets.dart';
import 'barber_shop_location_screen.dart';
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

  static const _cuts = '–';

  List<String> get _tags => profile.specialties
      .split(',')
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();

  String get _title =>
      profile.title.isEmpty ? 'Salon owner' : profile.title;

  bool get _onMap =>
      context.watch<ShopViewModel>().myShop != null;

  double get _healthScore {
    final shop = context.watch<ShopViewModel>().myShop;

    final done = [
      profile.name.isNotEmpty,
      profile.title.isNotEmpty,
      profile.about.isNotEmpty,
      _tags.isNotEmpty,
      shop?.shopPhoto != null,
      shop != null,
    ].where((v) => v).length;

    return done / 6;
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
          color: Colors.white,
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
                child: const Icon(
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

  // ---------------- Hero header ----------------

  Widget _hero() {
    final busy =
        context.watch<ShopViewModel>().saving ||
            context.watch<UserViewModel>().loading;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            BarberColors.greenDark,
            BarberColors.green,
          ],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: busy ? null : _toggleAccepting,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: profile.acceptingClients
                          ? const Color(0xFF6FD08C)
                          : BarberColors.muted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      profile.acceptingClients
                          ? 'Accepting new clients'
                          : 'Not accepting new clients',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: barberText(
                        12,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _avatar(),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SALON PROFILE',
                      style: barberText(
                        10.5,
                        weight: FontWeight.w800,
                        color: Colors.white70,
                        spacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: barberText(
                        24,
                        weight: FontWeight.w600,
                        color: Colors.white,
                        spacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 3),

                    // US75: Display the editable shop name.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            profile.shopName.isEmpty
                                ? '$_title · Set shop name'
                                : '$_title · ${profile.shopName}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: barberText(
                              12.5,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit shop name',
                          onPressed: busy ? null : _editShopName,
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: Colors.white70,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: busy ? null : _edit,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: BarberColors.greenDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Edit public profile',
                style: barberText(
                  14.5,
                  weight: FontWeight.w800,
                  color: BarberColors.greenDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: BarberColors.mint,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.6),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: profile.profilePhoto != null
          ? Image.memory(
        profile.profilePhoto!,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
      )
          : Text(
        _initials,
        style: barberText(
          16,
          weight: FontWeight.w800,
          color: BarberColors.greenDark,
        ),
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
        color: Colors.white,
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

    const divider = SizedBox(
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
                  stat(_cuts, 'cuts'),
                ],
              ),
              if (snapshot.hasError)
                TextButton(
                  onPressed: retry,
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
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'About your work',
                  style: barberText(
                    16,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              _pill('Public', size: 11),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            profile.about.isNotEmpty
                ? profile.about
                : 'Tell customers about your style. Tap Edit public profile to add it.',
            style: barberText(
              13,
              color: BarberColors.muted,
              height: 1.5,
            ),
          ),
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in _tags) _pill(t),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              size: 20,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: barberText(
                    14,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: barberText(
                    11.5,
                    color: BarberColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: BarberColors.ink,
          ),
        ],
      ),
    );
  }

  // Section title and plain rows, the same format as the customer profile.
  Widget _sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 4),
      child: Text(title, style: barberText(18, weight: FontWeight.w700, spacing: -0.4)),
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
        const Divider(height: 1, thickness: 1, color: BarberColors.line),
      ],
    );
  }

  Widget _profileHealth() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Profile health',
                  style: barberText(
                    16,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${(_healthScore * 100).round()}%',
                style: barberText(
                  12.5,
                  weight: FontWeight.w800,
                  color: BarberColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _healthScore,
              minHeight: 5,
              backgroundColor: BarberColors.soft,
              valueColor: const AlwaysStoppedAnimation(
                BarberColors.green,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _actionRow(
            icon: Icons.photo_camera_outlined,
            iconColor: BarberColors.amber,
            iconBackground: const Color(0xFFF6E7CF),
            title: 'Salon photo',
            subtitle: 'Add the photo customers see on Discover and Map.',
            onTap: _openShopPhoto,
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
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _hero(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                14,
                16,
                0,
              ),
              child: Column(
                // Every card fills the width, even with little inside.
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BarberSyncBanner(),
                  _stats(),
                  _card(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer reviews',
                          style: barberText(
                            16,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ShopReviewsSection(
                          barberId: profile.id,
                        ),
                      ],
                    ),
                  ),
                  _about(),
                  _profileHealth(),
                  _sectionHeading('Your salon'),
                  _row(
                    icon: Icons.location_on_outlined,
                    title: _onMap ? 'Salon location' : 'Add your salon to the map',
                    subtitle: _onMap
                        ? context.watch<ShopViewModel>().myShop!.address
                        : 'Customers can only find you once your pin is set.',
                    onTap: _openLocation,
                  ),
                  // Named barbers customers can choose from.
                  _row(
                    icon: Icons.groups_outlined,
                    title: 'Barbers',
                    subtitle: _barbersSubtitle(context.watch<ScheduleViewModel>().schedule),
                    onTap: _openBarbers,
                  ),
                  _row(
                    icon: Icons.visibility_outlined,
                    title: 'Preview as customer',
                    subtitle: 'See how your profile appears in search.',
                    onTap: () => showBarberToast(context, 'Customer preview coming soon'),
                  ),
                  _sectionHeading('Account'),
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
          ],
        ),
      ),
    );
  }
}