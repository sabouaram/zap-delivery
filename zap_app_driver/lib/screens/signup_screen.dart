import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/app_colors.dart';
import 'otp_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _NameInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final filtered = newValue.text.replaceAll(RegExp(r'[^a-zA-Z ]'), '');
    if (filtered.length > 25) {
      return oldValue;
    }
    return newValue.copyWith(
      text: filtered,
      selection: TextSelection.collapsed(offset: filtered.length),
    );
  }
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameController = TextEditingController();
  String _completeNumber = '';
  bool _isPhoneValid = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _nameValid {
    final name = _nameController.text.trim();
    return name.isNotEmpty &&
        name.length <= 25 &&
        RegExp(r'^[a-zA-Z ]+$').hasMatch(name);
  }

  bool _isValidForCountry(String rawNumber, String isoCode) {
    final digits = rawNumber.replaceAll(RegExp(r'[\s\-]+'), '');
    if (digits.isEmpty) return false;
    try {
      final country = countries.firstWhere((c) => c.code == isoCode);
      return digits.length >= country.minLength &&
          digits.length <= country.maxLength;
    } catch (_) {
      return false;
    }
  }

  String? _phoneValidator(PhoneNumber? phone) {
    if (phone == null || phone.number.isEmpty) {
      return 'Please enter your phone number';
    }
    final digits = phone.number.replaceAll(RegExp(r'[\s\-]+'), '');
    if (digits.isEmpty) {
      return 'Please enter your phone number';
    }
    if (!_isValidForCountry(digits, phone.countryISOCode)) {
      try {
        final country = countries.firstWhere(
          (c) => c.code == phone.countryISOCode,
        );
        if (country.minLength == country.maxLength) {
          return 'Phone number must be ${country.maxLength} digits for ${country.name}';
        }
        return 'Phone number must be ${country.minLength}–${country.maxLength} digits for ${country.name}';
      } catch (_) {
        return 'Invalid phone number';
      }
    }
    return null;
  }

  void _onPhoneChanged(PhoneNumber phone) {
    _completeNumber = phone.completeNumber;
    final isValid = _isValidForCountry(phone.number, phone.countryISOCode);
    if (isValid != _isPhoneValid) {
      setState(() => _isPhoneValid = isValid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Driver Sign Up'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              inputFormatters: [_NameInputFormatter()],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Full Name',
                hintText: 'Letters and spaces only, max 25',
                prefixIcon: const Icon(Icons.person_outline),
                counterText: '${_nameController.text.length}/25',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            IntlPhoneField(
              initialCountryCode: 'LB',
              disableLengthCheck: true,
              flagsButtonPadding: const EdgeInsets.only(left: 12, right: 4),
              dropdownIconPosition: IconPosition.trailing,
              dropdownIcon: const Icon(Icons.arrow_drop_down, size: 20),
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: 'Phone number',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
                counterText: '',
              ),
              validator: _phoneValidator,
              onChanged: _onPhoneChanged,
            ),

            if (auth.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  auth.error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: auth.isLoading || !_isPhoneValid || !_nameValid
                  ? null
                  : () async {
                      final ok = await auth.signup(
                        _nameController.text.trim(),
                        _completeNumber,
                      );
                      if (ok && mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OtpScreen(phoneNumber: _completeNumber),
                          ),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: auth.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Create Account',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}