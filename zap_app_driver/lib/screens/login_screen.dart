import 'package:flutter/material.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/app_colors.dart';
import 'otp_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _completeNumber = '';
  bool _isPhoneValid = false;
  String? _phoneError;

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
      setState(() {
        _isPhoneValid = isValid;
        if (isValid) _phoneError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom,
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  const Icon(
                    Icons.delivery_dining,
                    size: 80,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Zap Driver',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sign in to start delivering',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 40),
                  IntlPhoneField(
                    initialCountryCode: 'LB',
                    disableLengthCheck: true,
                    flagsButtonPadding: const EdgeInsets.only(
                      left: 12,
                      right: 4,
                    ),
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
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: auth.isLoading || !_isPhoneValid
                        ? null
                        : () async {
                            final ok = await auth.sendOtp(_completeNumber);
                            if (ok && mounted) {
                              Navigator.push(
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
                            'Send OTP',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SignupScreen()),
                    ),
                    child: const Text(
                      "Don't have an account? Sign up",
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
