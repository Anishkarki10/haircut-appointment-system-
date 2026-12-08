import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';
import 'barber_edit_profile_screen.dart';

/// Barber's details shown on the profile.
class BarberProfile {
  const BarberProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.specialty,
    this.title = 'Senior barber',
    this.about = '',
    this.acceptingClients = true,
    this.photo,
  });

  final String name;
  final String email;
  final String phone;
  // Comma-separated list, shown as chips.
  final String specialty;
  final String title;
  final String about;
  final bool acceptingClients;

  final String? photo;

  BarberProfile copyWith({
    String? name,
    String? specialty,
    String? title,
    String? about,
    bool? acceptingClients,
  }) {
    return BarberProfile(
      name: name ?? this.name,
      email: email,
      phone: phone,
      specialty: specialty ?? this.specialty,
      title: title ?? this.title,
      about: about ?? this.about,
      acceptingClients: acceptingClients ?? this.acceptingClients,
      photo: photo,
    );
  }
}

class BarberProfileScreen extends StatefulWidget {
  const BarberProfileScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<BarberProfileScreen> createState() => _BarberProfileScreenState();
}

class _BarberProfileScreenState extends State<BarberProfileScreen> {
  BarberProfile profile = const BarberProfile(
    name: 'Ram Malik',
    email: 'ram@northandco.com',
    phone: '07123 456789',
    specialty: 'Skin fades, Textured cuts, Beard work',
    about: "Clean fades, textured cuts and relaxed appointments. I'll always take time to understand the look you want.",
  );

  // Placeholder public-profile details until the barber data is connected.
  static const _shopName = 'North & Co.';
  static const _rating = '4.9';
  static const _reviews = '128';
  static const _cuts = '342';
  static const _healthScore = 0.85;

  List<String> get _tags => profile.specialty
      .split(',')
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();

  String get _initials {
    final parts = profile.name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<BarberProfile>(
      MaterialPageRoute(builder: (_) => BarberEditProfileScreen(profile: profile)),
    );
    if (updated == null || !mounted) return;
    setState(() => profile = updated);
    showBarberToast(context, 'Profile updated');
  }

  Future<void> _logout() async {
    final yes = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.fromLTRB(21, 25, 21, 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: Color(0xFFF9E5E3), shape: BoxShape.circle),
                child: const Icon(Icons.logout, color: BarberColors.red, size: 22),
              ),
            ),
            const SizedBox(height: 8),
            const BarberHeading(center: true, title: 'Log out?', copy: 'You can sign back in with your account ID.'),
            BarberButton(
              label: 'Log out',
              variant: BarberButtonVariant.danger,
              expand: true,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 5),
            BarberButton(label: 'Stay signed in', variant: BarberButtonVariant.quiet, onPressed: () => Navigator.pop(ctx, false)),
          ],
        ),
      ),
    );
    if (yes == true) widget.onLogout?.call();
  }

  // ---------------- Hero header ----------------

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BarberColors.greenDark, BarberColors.green],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() =>
                profile = profile.copyWith(acceptingClients: !profile.acceptingClients)),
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
                      color: profile.acceptingClients ? const Color(0xFF6FD08C) : BarberColors.muted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    profile.acceptingClients ? 'Accepting new clients' : 'Not accepting new clients',
                    style: barberText(12, weight: FontWeight.w700, color: Colors.white),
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
                    Text('BARBER PROFILE',
                        style: barberText(10.5, weight: FontWeight.w800, color: Colors.white70, spacing: 1.4)),
                    const SizedBox(height: 4),
                    Text(profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: barberText(24, weight: FontWeight.w600, color: Colors.white, spacing: -0.6)),
                    const SizedBox(height: 3),
                    Text('${profile.title} · $_shopName', style: barberText(12.5, color: Colors.white70)),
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
              onPressed: _edit,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: BarberColors.greenDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text('Edit public profile',
                  style: barberText(14.5, weight: FontWeight.w800, color: BarberColors.greenDark)),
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
        border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: profile.photo != null
          ? Image.asset(profile.photo!, width: 52, height: 52, fit: BoxFit.cover)
          : Text(_initials, style: barberText(16, weight: FontWeight.w800, color: BarberColors.greenDark)),
    );
  }

  // ---------------- Cards ----------------

  Widget _card({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) {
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
              Text(value, style: barberText(17, weight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label, style: barberText(11.5, color: BarberColors.muted)),
            ],
          ),
        );
    const divider = SizedBox(height: 34, child: VerticalDivider(width: 1, color: BarberColors.line));
    return _card(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          stat(_rating, 'rating'),
          divider,
          stat(_reviews, 'reviews'),
          divider,
          stat(_cuts, 'cuts'),
        ],
      ),
    );
  }

  Widget _pill(String label, {double size = 11.5}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: barberText(size, weight: FontWeight.w700, color: BarberColors.greenDark)),
    );
  }

  Widget _about() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('About your work', style: barberText(16, weight: FontWeight.w800))),
              _pill('Public', size: 11),
            ],
          ),
          const SizedBox(height: 12),
          if (profile.about.isNotEmpty)
            Text(profile.about, style: barberText(13, color: BarberColors.muted, height: 1.5)),
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final t in _tags) _pill(t)]),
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
            decoration: BoxDecoration(color: iconBackground, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: barberText(14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle, style: barberText(11.5, color: BarberColors.muted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: BarberColors.ink),
        ],
      ),
    );
  }

  Widget _profileHealth() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Profile health', style: barberText(16, weight: FontWeight.w800))),
              Text('${(_healthScore * 100).round()}%',
                  style: barberText(12.5, weight: FontWeight.w800, color: BarberColors.green)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: const LinearProgressIndicator(
              value: _healthScore,
              minHeight: 5,
              backgroundColor: BarberColors.soft,
              valueColor: AlwaysStoppedAnimation(BarberColors.green),
            ),
          ),
          const SizedBox(height: 14),
          _actionRow(
            icon: Icons.photo_camera_outlined,
            iconColor: BarberColors.amber,
            iconBackground: const Color(0xFFF6E7CF),
            title: 'Add recent work',
            subtitle: 'Profiles with fresh photos get more bookings.',
            onTap: () => showBarberToast(context, 'Photo uploads coming soon'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _hero(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                children: [
                  _stats(),
                  _about(),
                  _profileHealth(),
                  _card(
                    padding: const EdgeInsets.all(14),
                    child: _actionRow(
                      icon: Icons.person_outline,
                      iconColor: BarberColors.green,
                      iconBackground: BarberColors.mint,
                      title: 'Preview as customer',
                      subtitle: 'See how your profile appears in search.',
                      onTap: () => showBarberToast(context, 'Customer preview coming soon'),
                    ),
                  ),
                  _card(
                    padding: const EdgeInsets.all(14),
                    child: _actionRow(
                      icon: Icons.logout,
                      iconColor: BarberColors.red,
                      iconBackground: const Color(0xFFF9E5E3),
                      title: 'Log out',
                      subtitle: 'Sign out of your barber account.',
                      onTap: _logout,
                    ),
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
