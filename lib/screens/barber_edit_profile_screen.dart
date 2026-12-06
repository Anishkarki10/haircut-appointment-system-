import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_text_field.dart';
import '../widgets/barber_top_bar.dart';
import 'barber_profile_screen.dart';

/// Edit barber profile (Figma: Edit profile). Returns the updated
/// [BarberProfile] when "Save changes" is tapped.
class BarberEditProfileScreen extends StatefulWidget {
  const BarberEditProfileScreen({super.key, required this.profile});
  final BarberProfile profile;

  @override
  State<BarberEditProfileScreen> createState() => _BarberEditProfileScreenState();
}

class _BarberEditProfileScreenState extends State<BarberEditProfileScreen> {
  late final name = TextEditingController(text: widget.profile.name);
  late final email = TextEditingController(text: widget.profile.email);
  late final phone = TextEditingController(text: widget.profile.phone);
  late final specialty = TextEditingController(text: widget.profile.specialty);

  bool get _canSave => [name, email, phone].every((c) => c.text.trim().isNotEmpty);

  @override
  void dispose() {
    for (final c in [name, email, phone, specialty]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    Navigator.pop(
      context,
      BarberProfile(
        name: name.text.trim(),
        email: email.text.trim(),
        phone: phone.text.trim(),
        specialty: specialty.text.trim(),
        photo: widget.profile.photo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    void refresh(String _) => setState(() {});

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                children: [
                  const BarberBrandHeader(),
                  const BarberTopBar(title: 'Edit profile'),
                  const BarberHeading(
                    title: 'Keep your details current.',
                    copy: 'Customers see your name and specialty when they book with you.',
                  ),

                  // profile-photo-edit
                  Container(
                    margin: const EdgeInsets.only(bottom: 25),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: BarberColors.line),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        // 🖼 Barber photo
                        _Avatar(photo: widget.profile.photo, name: name.text, size: 58), // initials update as you type
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Profile photo', style: barberText(14, weight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              Text('A clear photo helps customers recognise you.',
                                  style: barberText(12, color: BarberColors.muted, height: 1.4)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        BarberButton(label: 'Change', variant: BarberButtonVariant.secondary, small: true, onPressed: () {}),
                      ],
                    ),
                  ),

                  BarberTextField(label: 'Full name', controller: name, icon: Icons.person_outline, hint: 'Your full name', onChanged: refresh),
                  BarberTextField(
                    label: 'Email',
                    controller: email,
                    icon: Icons.mail_outline,
                    hint: 'you@email.com',
                    keyboardType: TextInputType.emailAddress,
                    onChanged: refresh,
                  ),
                  BarberTextField(
                    label: 'Phone number',
                    controller: phone,
                    icon: Icons.phone_outlined,
                    hint: 'Your phone number',
                    keyboardType: TextInputType.phone,
                    onChanged: refresh,
                  ),
                  BarberTextField(label: 'Specialty', controller: specialty, icon: Icons.content_cut, hint: 'e.g. Fades & beard work'),

                  // profile-privacy-note
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(13)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 18, color: BarberColors.green),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Your contact details stay private',
                                  style: barberText(13, weight: FontWeight.w800, color: BarberColors.green)),
                              const SizedBox(height: 2),
                              Text('Customers only see your name, photo and specialty.',
                                  style: barberText(12, color: BarberColors.greenDark, height: 1.4)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: BarberButton(label: 'Save changes', expand: true, onPressed: _canSave ? _save : null),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma `avatar`: the photo if set, otherwise initials in a mint circle.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.photo, required this.name, required this.size});
  final String? photo;
  final String name;
  final double size;

  String get _initials {
    final letters = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).map((p) => p[0]).join();
    if (letters.isEmpty) return 'KT';
    return (letters.length > 2 ? letters.substring(0, 2) : letters).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      color: BarberColors.mint,
      alignment: Alignment.center,
      child: Text(_initials, style: barberText(size * 0.28, weight: FontWeight.w800, color: BarberColors.green)),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: photo != null
            ? Image.asset(photo!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => initials)
            : initials,
      ),
    );
  }
}
