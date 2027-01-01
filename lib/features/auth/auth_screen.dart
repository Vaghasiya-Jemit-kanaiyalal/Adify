import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../consent/consent_sheet.dart';

/// Phase 4 Phone OTP sign-in screen (`+91` India allowlist, DPDP consent gate,
/// uniform error messaging to prevent phone enumeration).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final TextEditingController _phoneCtrl = TextEditingController(text: '+91');
  final TextEditingController _otpCtrl = TextEditingController();
  static final RegExp _indiaPhoneRegex = RegExp(r'^\+91[6-9]\d{9}$');

  bool _otpSent = false;
  bool _busy = false;
  String? _statusMessage;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final String phone = _phoneCtrl.text.trim();
    if (!_indiaPhoneRegex.hasMatch(phone)) {
      setState(() => _statusMessage = 'Enter a valid +91 10-digit mobile number.');
      return;
    }
    final bool accepted = await showDpdpConsentSheet(context);
    if (!accepted) {
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final authRepo = ref.read(authRepositoryProvider);
      if (authRepo == null) {
        setState(() {
          _statusMessage =
              'Cloud OTP backend not configured in this build (run with SUPABASE_URL / SUPABASE_ANON_KEY).';
        });
        return;
      }
      await authRepo.sendOtp(phone);
      setState(() {
        _otpSent = true;
        _statusMessage = 'If eligible, a 6-digit OTP has been sent.';
      });
    } catch (_) {
      setState(() => _statusMessage = 'Could not send OTP right now. Try again later.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    final String phone = _phoneCtrl.text.trim();
    final String otp = _otpCtrl.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() => _statusMessage = 'Enter the 6-digit OTP.');
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final authRepo = ref.read(authRepositoryProvider);
      if (authRepo == null) {
        return;
      }
      final String userId = await authRepo.verifyOtp(e164Phone: phone, otp: otp);
      ref.read(activeUserIdProvider.notifier).state = userId;
      ref.invalidate(userProfileProvider);
      ref.invalidate(businessProfileProvider);
      ref.invalidate(myDesignsProvider);
      ref.invalidate(entitlementProvider);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      setState(() => _statusMessage = 'Verification failed. Check code and retry.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final bool backendConfigured = ref.watch(authRepositoryProvider) != null;

    return Scaffold(
      backgroundColor: AppTheme.surfaceSubtle,
      appBar: AppBar(title: Text(strings.otpTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          SoftCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppTheme.brandBlueSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.sms_outlined,
                        color: AppTheme.brandBlue,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.brandBlueSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppTheme.brandBlueBorder),
                      ),
                      child: Text(
                        strings.comingSoonBadge,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'Sync your shop designs',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.otpComingSoonBody,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.inkMuted,
                    height: 1.4,
                  ),
                ),
                if (backendConfigured) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    enabled: !_otpSent && !_busy,
                    decoration: const InputDecoration(
                      labelText: 'Mobile (+91XXXXXXXXXX)',
                    ),
                  ),
                  if (_otpSent) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration:
                          const InputDecoration(labelText: '6-digit OTP'),
                    ),
                  ],
                ],
                if (_statusMessage != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm + 2),
                    decoration: BoxDecoration(
                      color: AppTheme.brandBlueSoft,
                      borderRadius: BorderRadius.circular(AppRadii.control),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.brandBlueDeep,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: !backendConfigured || _busy
                      ? null
                      : (_otpSent ? _verifyOtp : _sendOtp),
                  child: Text(
                    !backendConfigured
                        ? strings.comingSoonBadge
                        : (_otpSent ? 'Verify OTP' : 'Send OTP'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
