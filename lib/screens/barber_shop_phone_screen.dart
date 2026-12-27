// US96: the salon chooses a phone number customers can call. It is saved only
// on the public listing; the owner's account number stays private.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/shared/user_model.dart';
import '../utils/shared/app_validators.dart';
import '../viewmodel/shared/shop_view_model.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_toast.dart';
import '../widgets/barber_top_bar.dart';
import '../widgets/shared/app_message.dart';

class BarberShopPhoneScreen extends StatefulWidget {
  const BarberShopPhoneScreen({super.key, required this.barber});

  final UserModel barber;

  @override
  State<BarberShopPhoneScreen> createState() => _BarberShopPhoneScreenState();
}

class _BarberShopPhoneScreenState extends State<BarberShopPhoneScreen> {
  final formKey = GlobalKey<FormState>();
  final phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Start from the number already on the listing, if any.
    phone.text = AppValidators.nationalPhone(context.read<ShopViewModel>().myShop?.phone ?? '');
  }

  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  String get _accountNumber => AppValidators.nationalPhone(widget.barber.contact);

  Future<void> _save(String number) async {
    final shops = context.read<ShopViewModel>();
    final ok = await shops.updateShopPhone(widget.barber.id, number);
    if (!mounted) return;
    if (ok) {
      showBarberToast(context, number.isEmpty ? 'Phone number hidden' : 'Phone number saved');
      Navigator.pop(context, true);
    } else {
      showBarberToast(context, AppMessage.friendlyError(shops.error));
    }
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!formKey.currentState!.validate()) return;
    final number = AppValidators.shopPhoneToSave(phone.text);
    if (number.isEmpty) {
      showBarberToast(context, 'Enter a number, or use Hide my number');
      return;
    }
    _save(number);
  }

  @override
  Widget build(BuildContext context) {
    final shops = context.watch<ShopViewModel>();
    final saved = shops.myShop?.phone ?? '';

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            children: [
              const BarberTopBar(title: 'Salon phone'),
              const SizedBox(height: 8),
              Text('CUSTOMERS CAN CALL',
                  style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
              const SizedBox(height: 6),
              Text('Show a phone number on your salon page',
                  style: barberText(22, weight: FontWeight.w700, spacing: -0.4, height: 1.2)),
              const SizedBox(height: 6),
              Text('Customers see it on your page and can tap to call. '
                  'Use a mobile or the salon landline with its area code.',
                  style: barberText(13.5, color: BarberColors.muted, height: 1.45)),
              const SizedBox(height: 20),
              Text('Phone number', style: barberText(13, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('shop-phone'),
                controller: phone,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                validator: AppValidators.shopPhone,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: (_) => setState(() {}),
                style: barberText(14.5, weight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: '98XXXXXXXX or 01-4412345',
                  hintStyle: barberText(14, color: BarberColors.muted),
                  prefixIcon: const Icon(Icons.call_outlined, size: 19, color: BarberColors.muted),
                  prefixText: '+977 ',
                  prefixStyle: barberText(14.5, weight: FontWeight.w600, color: BarberColors.muted),
                  errorMaxLines: 2,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: BarberColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: BarberColors.green, width: 1.5),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: BarberColors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: BarberColors.red, width: 1.5),
                  ),
                ),
              ),
              // A quick fill with the number the owner signed up with.
              if (_accountNumber.isNotEmpty && phone.text != _accountNumber)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => phone.text = _accountNumber),
                    icon: const Icon(Icons.person_outline, size: 18, color: BarberColors.green),
                    label: Text('Use my account number ($_accountNumber)',
                        style: barberText(13, weight: FontWeight.w600, color: BarberColors.green)),
                  ),
                ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lock_outline, size: 18, color: BarberColors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('This number is public. Your account number stays private unless you use it here.',
                          style: barberText(12.5, height: 1.4)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              BarberButton(
                label: shops.saving ? 'Saving...' : 'Save number',
                icon: Icons.check,
                expand: true,
                onPressed: shops.saving ? null : _submit,
              ),
              if (saved.isNotEmpty) ...[
                const SizedBox(height: 8),
                BarberButton(
                  label: 'Hide my number',
                  icon: Icons.visibility_off_outlined,
                  variant: BarberButtonVariant.secondary,
                  expand: true,
                  onPressed: shops.saving ? null : () => _save(''),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
