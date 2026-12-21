import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:haircut_appointment_booking_system/constants/customer/customer_app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/customer/customer_service_catalog.dart';
import '../lib/firebase_options.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_user_model.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_shop_repo.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_shop_repo_impl.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_user_repo_impl.dart';

// Run this file separately from the normal KapalTime application.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode) return;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (Firebase.app().options.projectId != 'kapaltime') {
    throw StateError('Wrong Firebase project.');
  }
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      scaffoldBackgroundColor: AppColors.background,
    ),
    home: const PublishShopPage(),
  ));
}

class PublishShopPage extends StatefulWidget {
  const PublishShopPage({super.key});

  @override
  State<PublishShopPage> createState() => _PublishShopPageState();
}

class _PublishShopPageState extends State<PublishShopPage> {
  final users = UserRepoImpl();
  final shops = ShopRepoImpl();
  final email = TextEditingController();
  final password = TextEditingController();
  final address = TextEditingController();
  final latitude = TextEditingController();
  final longitude = TextEditingController();
  final selected = <String>[];

  UserModel? barber;
  bool busy = false;
  bool authorized = false;
  bool published = false;
  String message = '';

  // Sign in as the barber, not as an administrator or a customer.
  Future<void> login() async {
    setState(() { busy = true; message = ''; });
    try {
      final uid = await users.login(email.text.trim(), password.text);
      final model = await users.getUserByID(uid);
      if (!model.isBarber || !model.isApproved) {
        throw StateError('Use a verified and approved barber account.');
      }
      if (await shops.getMyShop(uid) != null) {
        throw StateError('This account already has a shop. Edit it in the barber app.');
      }
      if (!mounted) return;
      setState(() {
        barber = model;
        address.text = model.address;
        selected.clear();
        selected.addAll(model.services.where((id) =>
            serviceCatalog.any((service) => service.id == id)).toSet());
        authorized = false;
        published = false;
        message = 'Signed in. Confirm the exact shop location and services.';
      });
    } catch (error) {
      try { await users.signOut(); } catch (_) {}
      if (mounted) setState(() => message = error.toString());
    } finally {
      if (mounted) {
        password.clear();
        setState(() => busy = false);
      }
    }
  }

  // Reuse the existing catalog and repositories. No new Firestore fields.
  Future<void> publish() async {
    final model = barber;
    final lat = double.tryParse(latitude.text.trim());
    final lng = double.tryParse(longitude.text.trim());
    if (model == null || busy || published) return;
    if (!authorized || address.text.trim().isEmpty ||
        address.text.trim().length > 500 || lat == null || lng == null ||
        !isValidShopPoint(lat, lng) || selected.isEmpty) {
      setState(() => message = 'Confirm authorization, address, valid coordinates and at least one service.');
      return;
    }
    setState(() { busy = true; message = ''; });
    bool profileSaved = false;
    try {
      // Recheck the signed-in account and approval before saving anything.
      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser == null || authUser.uid != model.id) {
        throw StateError('Sign in again.');
      }
      await authUser.reload();
      if (FirebaseAuth.instance.currentUser?.emailVerified != true) {
        throw StateError('Verify your email before publishing.');
      }
      await authUser.getIdToken(true);
      final fresh = await users.getUserByID(model.id);
      if (!fresh.isBarber || !fresh.isApproved) {
        throw StateError('Barber approval is required.');
      }
      if (await shops.getMyShop(fresh.id) != null) {
        throw StateError('A shop already exists. Edit it in the normal barber app.');
      }
      // Keep the private profile and published service menu in step.
      final updated = fresh.copyWith(
        services: List<String>.of(selected),
        acceptingClients: true,
      );
      await users.editProfile(fresh.id, updated);
      profileSaved = true;
      await shops.saveMyShop(updated,
          address: address.text.trim(), latitude: lat, longitude: lng);
      if (!mounted) return;
      setState(() {
        barber = updated;
        published = true;
        message = 'Shop saved. Refresh Discover or Map in the normal app.';
      });
    } catch (error) {
      if (mounted) setState(() => message = profileSaved
          ? 'Profile saved, but shop publishing failed or could not be confirmed: $error. Check the shop in the normal app before retrying.'
          : error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // Sign out before setting up the next account.
  Future<void> logout() async {
    setState(() => busy = true);
    try {
      await users.signOut();
      if (!mounted) return;
      setState(() {
        barber = null;
        email.clear(); password.clear(); address.clear();
        latitude.clear(); longitude.clear(); selected.clear();
        authorized = false; published = false; message = '';
      });
    } catch (error) {
      if (mounted) setState(() => message = error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // A small reusable field keeps the setup form easy to read.
  Widget field(TextEditingController controller, String label, {
    bool secret = false, TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      enabled: !busy && !published,
      obscureText: secret,
      autocorrect: !secret,
      enableSuggestions: !secret,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
    ),
  );

  @override
  void dispose() {
    for (final controller in [email, password, address, latitude, longitude]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = barber;
    return Scaffold(
      appBar: AppBar(title: const Text('Shop setup')),
      body: SafeArea(child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Live Firebase — only publish businesses you are authorized to represent.'),
          const SizedBox(height: 20),
          if (model == null) ...[
            const Text('Register, verify and obtain approval in the normal app first.'),
            const SizedBox(height: 12),
            field(email, 'Barber email', keyboard: TextInputType.emailAddress),
            field(password, 'KapalTime password', secret: true),
            FilledButton(onPressed: busy ? null : login, child: const Text('Sign in as barber')),
          ] else ...[
            Text(model.shopName, style: Theme.of(context).textTheme.headlineSmall),
            Text(model.name),
            const SizedBox(height: 16),
            const Text('Copy the exact coordinates from the confirmed business location.'),
            const SizedBox(height: 12),
            field(address, 'Full shop address'),
            field(latitude, 'Latitude', keyboard: const TextInputType.numberWithOptions(decimal: true, signed: true)),
            field(longitude, 'Longitude', keyboard: const TextInputType.numberWithOptions(decimal: true, signed: true)),
            const Text('Services actually offered'),
            for (final service in serviceCatalog)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(service.name),
                subtitle: Text('${formatRupees(service.price)} · ${service.minutes} min'),
                value: selected.contains(service.id),
                onChanged: busy || published ? null : (value) => setState(() {
                  if (value == true) { selected.add(service.id); }
                  else { selected.remove(service.id); }
                }),
              ),
            Text('Starting price: ${startingPriceFor(selected) == null ? 'Not listed' : formatRupees(startingPriceFor(selected)!)}'),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('I am authorized to publish this shop, its location and services, and it is accepting clients.'),
              value: authorized,
              onChanged: busy || published ? null : (value) => setState(() => authorized = value ?? false),
            ),
            FilledButton(onPressed: busy || published || !authorized ? null : publish,
                child: const Text('Publish to KapalTime')),
            TextButton(onPressed: busy ? null : logout, child: const Text('Sign out / next account')),
          ],
          if (busy) const LinearProgressIndicator(),
          if (message.isNotEmpty) Padding(
              padding: const EdgeInsets.only(top: 12), child: Text(message)),
        ],
      )),
    );
  }
}
