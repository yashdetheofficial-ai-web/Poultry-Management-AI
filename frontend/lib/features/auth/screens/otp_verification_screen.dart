import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:poultry_ai/l10n/app_localizations.dart';
import '../../../core/constants/colors.dart';
import '../../../widgets/neon_button.dart';
import '../../../widgets/otp_field.dart';
import '../../../widgets/animated_background.dart';

class OTPVerificationScreen extends StatefulWidget {
  final String email;
  
  const OTPVerificationScreen({super.key, required this.email});

  @override
  State<OTPVerificationScreen> createState() => _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends State<OTPVerificationScreen> {
  bool _isVerifying = false;
  Timer? _timer;
  int _timerStart = 30;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    setState(() {
      _timerStart = 30;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (_timerStart == 0) {
        setState(() {
          timer.cancel();
        });
      } else {
        setState(() {
          _timerStart--;
        });
      }
    });
  }

  Future<void> _resendOTP() async {
    if (_timerStart > 0) return;
    try {
      await Supabase.instance.client.auth.signInWithOtp(
        email: widget.email,
        emailRedirectTo: 'io.supabase.poultryai://login-callback/',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.otpResentMsg)),
        );
      }
      _startTimer();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context)!.failedResendOtp} $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _verifyOTP(String otp) async {
    setState(() {
      _isVerifying = true;
    });
    
    try {
      try {
        await Supabase.instance.client.auth.verifyOTP(
          type: OtpType.signup,
          email: widget.email,
          token: otp,
        );
      } catch (_) {
        // Fallback to email/magiclink if signup fails (means user is logging in)
        await Supabase.instance.client.auth.verifyOTP(
          type: OtpType.email,
          email: widget.email,
          token: otp,
        );
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.otpVerified)),
        );
        context.go('/dashboard');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context)!.verificationFailed} $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios, color: AppColors.textPrimary),
                    onPressed: () => context.pop(),
                  ),
                ),
                const SizedBox(height: 40),
                FadeInDown(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.1),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.security, size: 40, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 30),
                FadeInUp(
                  child: Text(
                    AppLocalizations.of(context)!.otpVerification,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: AppColors.primary,
                        ),
                  ),
                ),
                const SizedBox(height: 10),
                FadeInUp(
                  delay: const Duration(milliseconds: 200),
                  child: Text(
                    '${AppLocalizations.of(context)!.enterCodeSent}${widget.email}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 40),
                FadeInUp(
                  delay: const Duration(milliseconds: 400),
                  child: OTPField(
                    length: 8,
                    onCompleted: _verifyOTP,
                  ),
                ),
                const SizedBox(height: 30),
                FadeInUp(
                  delay: const Duration(milliseconds: 500),
                  child: NeonButton(
                    text: AppLocalizations.of(context)!.verifyOTP,
                    isLoading: _isVerifying,
                    onPressed: () => _verifyOTP('123456'),
                  ),
                ),
                const SizedBox(height: 30),
                FadeInUp(
                  delay: const Duration(milliseconds: 600),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      Text(AppLocalizations.of(context)!.didNotReceiveCode, style: Theme.of(context).textTheme.bodyMedium),
                      GestureDetector(
                        onTap: _timerStart == 0 ? _resendOTP : null,
                        child: Text(
                          _timerStart > 0 
                              ? '${AppLocalizations.of(context)!.resend} (00:${_timerStart.toString().padLeft(2, '0')})'
                              : AppLocalizations.of(context)!.resend,
                          style: TextStyle(
                            color: _timerStart > 0 ? Colors.grey : AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FadeInUp(
                  delay: const Duration(milliseconds: 700),
                  child: GestureDetector(
                    onTap: () => context.pop(),
                    child: Text(
                      AppLocalizations.of(context)!.changeEmailAddress,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
