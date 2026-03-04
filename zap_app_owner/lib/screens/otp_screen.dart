import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/app_colors.dart';
import '../widgets/custom_button.dart';
import 'main_screen.dart';

class OtpScreen extends StatefulWidget {
  final String phoneNumber;

  const OtpScreen({super.key, required this.phoneNumber});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otpController = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _timer;
  int _remainingSeconds = 5 * 60;
  bool _canResend = false;
  bool _isBlocked = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startTimer() {
    if (_isBlocked) return;

    _canResend = false;
    _remainingSeconds = 5 * 60;

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isBlocked) {
        timer.cancel();
        return;
      }

      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  void _handleAccountBlocked() {
    if (_isBlocked) return;
    _timer?.cancel();
    setState(() {
      _isBlocked = true;
      _canResend = false;
    });
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _maskPhoneNumber(String phoneNumber) {
    final cleaned = phoneNumber.replaceAll(' ', '');
    if (cleaned.startsWith('+961') && cleaned.length >= 11) {
      final prefix = cleaned.substring(0, 7);
      final suffix = cleaned.substring(cleaned.length - 2);
      return '$prefix****$suffix';
    }
    return cleaned;
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: isError ? AppColors.error : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _handleVerifyOtp() async {
    if (_isBlocked || _isLoading) return;

    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _showSnackBar('Please enter the complete 6-digit code');
      return;
    }

    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      final success = await authProvider.verifyOtpAndLogin(
        widget.phoneNumber,
        otp,
      );

      setState(() => _isLoading = false);
      if (!mounted) return;

      if (success) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainScreen()),
          (_) => false,
        );
      } else {
        final error = authProvider.errorMessage ?? 'Invalid OTP';

        if (error.contains('blocked account')) {
          _handleAccountBlocked();
          _showSnackBar(
              'Your account has been blocked. Please contact support.');
        } else {
          _showSnackBar(error);
        }
      }
    } catch (_) {
      setState(() => _isLoading = false);
      _showSnackBar('Check your connection or try again');
    }
  }

  Future<void> _handleResendOtp() async {
    if (!_canResend || _isBlocked || _isLoading) return;

    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      final result = await authProvider.sendOtp(widget.phoneNumber);

      setState(() => _isLoading = false);
      if (!mounted) return;

      if (result['success'] == true) {
        _showSnackBar('OTP sent via WhatsApp', isError: false);
        _otpController.clear();
        _focusNode.requestFocus();
        _startTimer();
      } else {
        final error = (result['error'] ?? '') as String;

        if (error.contains('blocked account')) {
          _handleAccountBlocked();
          _showSnackBar(
              'Your account has been blocked. Please contact support.');
        } else {
          _showSnackBar(error.isNotEmpty ? error : 'Failed to resend OTP');
        }
      }
    } catch (_) {
      setState(() => _isLoading = false);
      _showSnackBar('Check your connection or try again');
    }
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 50,
      height: 56,
      textStyle: GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: _isBlocked ? null : () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              Text(
                'Verify OTP',
                style: GoogleFonts.inter(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'A 6-digit code has been sent via WhatsApp to\n${_maskPhoneNumber(widget.phoneNumber)}',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 40),
              if (_isBlocked)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Your account has been blocked. Please contact support.',
                    style: GoogleFonts.inter(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else ...[
                Text(
                  'Enter Code',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Pinput(
                    controller: _otpController,
                    focusNode: _focusNode,
                    length: 6,
                    defaultPinTheme: defaultPinTheme,
                    focusedPinTheme: focusedPinTheme,
                    submittedPinTheme: submittedPinTheme,
                    keyboardType: TextInputType.number,
                    onCompleted: (_) => _handleVerifyOtp(),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Center(
                child: Text(
                  _isBlocked
                      ? 'Verification disabled'
                      : _canResend
                          ? 'OTP expired'
                          : 'Time remaining: ${_formatTime(_remainingSeconds)}',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _isBlocked || _canResend
                        ? AppColors.error
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              CustomButton(
                text: 'Verify',
                onPressed: !_isBlocked &&
                        _otpController.text.length == 6 &&
                        !_canResend
                    ? _handleVerifyOtp
                    : null,
                isLoading: _isLoading,
              ),
              const SizedBox(height: 16),
              CustomButton(
                text: 'Resend OTP',
                isOutlined: true,
                onPressed: !_isBlocked && _canResend ? _handleResendOtp : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
