import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/app_colors.dart';
import '../widgets/custom_button.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _phoneError;
  String _completeNumber = '';
  bool _isPhoneValid = false;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _handleSendOtp() async {
    final isFormValid = _formKey.currentState!.validate();
    if (!isFormValid || !_isPhoneValid) {
      if (!_isPhoneValid) {
        setState(() => _phoneError = 'Please enter a valid phone number');
      }
      return;
    }

    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      final result = await authProvider.sendOtp(_completeNumber);

      setState(() => _isLoading = false);
      if (!mounted) return;

      if (result['success'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpScreen(phoneNumber: _completeNumber),
          ),
        );
      } else {
        final error = (result['error'] ?? '') as String;

        if (error.contains('blocked account')) {
          _showError('Your account is blocked. Please contact support.');
        } else if (error.contains('Invalid account')) {
          _showError('No account found with this phone number.');
        } else if (error.contains('ClientException') ||
            error.contains('Network error') ||
            error.contains('SocketException')) {
          _showError("Can't connect to the server, check your connection");
        } else {
          _showError(
            error.isNotEmpty
                ? error
                : "Can't connect to the server, check your connection",
          );
        }
      }
    } catch (_) {
      setState(() => _isLoading = false);
      _showError("Can't connect to the server, check your connection");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                Center(
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.delivery_dining,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Welcome Back',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to manage your restaurant',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 48),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phone Number',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    IntlPhoneField(
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                      dropdownTextStyle: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      initialCountryCode: 'LB',
                      disableLengthCheck: true,
                      flagsButtonPadding: const EdgeInsets.only(
                        left: 12,
                        right: 4,
                      ),
                      dropdownIconPosition: IconPosition.trailing,
                      dropdownIcon: Icon(
                        Icons.arrow_drop_down,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter your phone number',
                        hintStyle: GoogleFonts.inter(
                          color: AppColors.textSecondary.withOpacity(0.6),
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 2,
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
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 12,
                        ),
                        counterText: '',
                      ),
                      onChanged: (PhoneNumber phone) {
                        _completeNumber = phone.completeNumber;
                        final digits = phone.number;
                        _isPhoneValid = digits.isNotEmpty && digits.length >= 6;
                        if (_phoneError != null) {
                          setState(() => _phoneError = null);
                        }
                      },
                      validator: (PhoneNumber? phone) {
                        if (phone == null || phone.number.isEmpty) {
                          _phoneError = 'Please enter your phone number';
                          return '';
                        }
                        if (phone.number.length < 6) {
                          _phoneError = 'Enter a valid phone number';
                          return '';
                        }
                        _phoneError = null;
                        return null;
                      },
                    ),
                    if (_phoneError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _phoneError!,
                        style: GoogleFonts.inter(
                          color: Colors.red,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 40),
                CustomButton(
                  text: 'Continue',
                  onPressed: _handleSendOtp,
                  isLoading: _isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
