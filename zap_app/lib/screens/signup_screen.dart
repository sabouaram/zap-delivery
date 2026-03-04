import 'package:flutter/material.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:provider/provider.dart';
import 'package:zap_app/widgets/custom_button.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import 'otp_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({Key? key}) : super(key: key);

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  String _completeNumber = '';
  bool _isPhoneValid = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    super.dispose();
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

  Future<void> _handleSignup() async {
    final isFormValid = _formKey.currentState!.validate();
    if (!isFormValid || !_isPhoneValid) {
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    Helpers.showLoadingDialog(context);

    try {
      final response = await authProvider.signup(
        fullName: _fullNameController.text.trim(),
        phoneNumber: _completeNumber,
      );

      Helpers.hideLoadingDialog(context);

      if (response.success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                OtpScreen(phoneNumber: _completeNumber, isSignup: true),
          ),
        );
      } else {
        Helpers.showSnackBar(context, 'Please try again', isError: true);
      }
    } catch (_) {
      Helpers.hideLoadingDialog(context);
      Helpers.showSnackBar(
        context,
        "Can't connect to the server, check your connection",
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                const Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign up to get started with Zap Delivery',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 40),

                TextFormField(
                  controller: _fullNameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    hintText: 'Enter your full name',
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.border,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.primary,
                        width: 1.8,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.red,
                        width: 1.5,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.red,
                        width: 1.8,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your full name';
                    }

                    final trimmedValue = value.trim();

                    if (trimmedValue.length < 3) {
                      return 'Name must be at least 3 characters';
                    }

                    if (trimmedValue.length > 25) {
                      return 'Name cannot exceed 25 characters';
                    }

                    final nameRegex = RegExp(r'^[a-zA-Z ]+$');
                    if (!nameRegex.hasMatch(trimmedValue)) {
                      return 'Name can only contain letters and spaces';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                IntlPhoneField(
                  initialCountryCode: 'LB',
                  disableLengthCheck: true,
                  flagsButtonPadding: const EdgeInsets.only(left: 12, right: 4),
                  dropdownIconPosition: IconPosition.trailing,
                  dropdownIcon: Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.border,
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.primary,
                        width: 1.8,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.red,
                        width: 1.5,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.red,
                        width: 1.8,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                    counterText: '',
                  ),
                  validator: _phoneValidator,
                  onChanged: _onPhoneChanged,
                ),

                const SizedBox(height: 32),
                CustomButton(text: 'Sign Up', onPressed: _handleSignup),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
