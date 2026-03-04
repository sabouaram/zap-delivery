import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zap_app/screens/home_screen.dart';
import 'package:zap_app/widgets/custom_button.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class OtpScreen extends StatefulWidget {
  final String phoneNumber;
  final bool isSignup;

  const OtpScreen({Key? key, required this.phoneNumber, required this.isSignup})
    : super(key: key);

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _otpControllers = List.generate(
    AppConstants.otpLength,
    (_) => TextEditingController(),
  );

  final List<FocusNode> _focusNodes = List.generate(
    AppConstants.otpLength,
    (_) => FocusNode(),
  );

  Timer? _timer;
  int _remainingSeconds = AppConstants.otpExpiryMinutes * 60;
  bool _canResend = false;
  bool _isBlocked = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    if (_isBlocked) return;

    _canResend = false;
    _remainingSeconds = AppConstants.otpExpiryMinutes * 60;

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

  String _getOtpCode() => _otpControllers.map((e) => e.text).join();

  bool _isOtpComplete() => _getOtpCode().length == AppConstants.otpLength;

  String _formatPhoneNumberNoSpaces(String phoneNumber) {
    final cleaned = phoneNumber.replaceAll(' ', '');
    if (cleaned.startsWith('+961') && cleaned.length >= 11) {
      final prefix = cleaned.substring(0, 7);
      final suffix = cleaned.substring(cleaned.length - 2);
      return '$prefix****$suffix';
    }
    return cleaned;
  }

  Future<void> _handleVerifyOtp() async {
    if (_isBlocked) return;

    if (!_isOtpComplete()) {
      Helpers.showSnackBar(context, 'Please enter complete OTP', isError: true);
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    Helpers.showLoadingDialog(context);

    try {
      final response = await authProvider.verifyOtpAndLogin(
        phoneNumber: widget.phoneNumber,
        otp: _getOtpCode(),
      );

      Helpers.hideLoadingDialog(context);

      if (response.success) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (_) => false,
        );
      } else {
        if (response.error == 'blocked account') {
          _handleAccountBlocked();
        }

        Helpers.showSnackBar(
          context,
          response.error ?? 'Invalid OTP',
          isError: true,
        );
      }
    } catch (_) {
      Helpers.hideLoadingDialog(context);
      Helpers.showSnackBar(
        context,
        'Check your connection or try again',
        isError: true,
      );
    }
  }

  Future<void> _handleResendOtp() async {
    if (!_canResend || _isBlocked) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    Helpers.showLoadingDialog(context);

    try {
      final response = await authProvider.sendOtp(
        phoneNumber: widget.phoneNumber,
      );

      Helpers.hideLoadingDialog(context);

      if (response.success) {
        Helpers.showSnackBar(context, 'OTP sent via WhatsApp');
        _startTimer();

        for (final c in _otpControllers) {
          c.clear();
        }
        _focusNodes.first.requestFocus();
      } else {
        if (response.error == 'blocked account') {
          _handleAccountBlocked();
        }

        Helpers.showSnackBar(
          context,
          response.error ?? 'Failed to resend OTP',
          isError: true,
        );
      }
    } catch (_) {
      Helpers.hideLoadingDialog(context);
      Helpers.showSnackBar(
        context,
        'Check your connection or try again',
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
          onPressed: _isBlocked ? null : () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text(
                'Verify OTP',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'A 6-digit code has been sent via WhatsApp to\n${_formatPhoneNumberNoSpaces(widget.phoneNumber)}',
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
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
                  child: const Text(
                    'Your account has been blocked. Please contact support.',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(AppConstants.otpLength, (index) {
                    return SizedBox(
                      width: 50,
                      child: TextField(
                        controller: _otpControllers[index],
                        focusNode: _focusNodes[index],
                        enabled: !_isBlocked,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                              width: 1.5,
                            ),
                          ),
                        ),
                        onChanged: (value) {
                          if (value.isNotEmpty &&
                              index < AppConstants.otpLength - 1) {
                            _focusNodes[index + 1].requestFocus();
                          } else if (value.isEmpty && index > 0) {
                            _focusNodes[index - 1].requestFocus();
                          }
                          setState(() {});
                        },
                      ),
                    );
                  }),
                ),

              const SizedBox(height: 32),

              Center(
                child: Text(
                  _isBlocked
                      ? 'Verification disabled'
                      : _canResend
                      ? 'OTP expired'
                      : 'Time remaining: ${_formatTime(_remainingSeconds)}',
                  style: TextStyle(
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
                text: 'Validate',
                onPressed: !_isBlocked && _isOtpComplete() && !_canResend
                    ? _handleVerifyOtp
                    : null,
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
