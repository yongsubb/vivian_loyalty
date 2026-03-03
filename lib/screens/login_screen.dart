import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home_screen.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

// ═══════════════════════════════════════════════════════════════
// Login Screen
// ═══════════════════════════════════════════════════════════════

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _memberNumberController = TextEditingController();
  final _phoneController = TextEditingController();
  final ApiService _api = ApiService();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _memberNumberController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final res = await _api.requestOtp(
      memberNumber: _memberNumberController.text.trim(),
      phone: _phoneController.text.trim(),
      channel: 'email',
    );

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = res.success ? null : (res.message ?? 'Failed to send OTP');
    });

    final otpRef = res.data?.otpRef;
    if (res.success && otpRef != null && otpRef.trim().isNotEmpty) {
      final memberNumber = _memberNumberController.text.trim();
      final phone = _phoneController.text.trim();
      final expires = res.data?.expiresInSeconds;
      final devOtp = res.data?.devOtp;
      final channel = res.data?.channel;
      final destination = res.data?.destination;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpVerifyScreen(
            memberNumber: memberNumber,
            phone: phone,
            initialOtpRef: otpRef,
            initialExpiresInSeconds: expires,
            initialDevOtp: devOtp,
            initialChannel: channel,
            initialDestination: destination,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: Stack(
        children: [
          // ── Gradient header background ──
          Container(
            height: 340,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark.withValues(alpha: 0.92),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Stack(
              children: [
                // Decorative circles
                Positioned(
                  right: -50,
                  top: -40,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                Positioned(
                  left: -30,
                  top: 80,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                Positioned(
                  right: 40,
                  bottom: 60,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Content over gradient ──
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),

                      // ── Brand icon on gradient ──
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.card_giftcard_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Vivian Loyalty',
                        style: tt.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in to view your rewards',
                        style: tt.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 36),

                      // ── Form card ──
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.10),
                              blurRadius: 32,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Section label
                                Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.verified_rounded,
                                        size: 18,
                                        color: cs.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Member Login',
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),

                                // Member number
                                TextFormField(
                                  controller: _memberNumberController,
                                  enabled: !_loading,
                                  decoration: InputDecoration(
                                    labelText: 'Member Number',
                                    hintText: 'Enter your member number',
                                    prefixIcon: const Icon(
                                      Icons.badge_outlined,
                                    ),
                                    fillColor: AppColors.secondary.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                  textInputAction: TextInputAction.next,
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Member number is required';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Phone number
                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  enabled: !_loading,
                                  decoration: InputDecoration(
                                    labelText: 'Phone Number',
                                    hintText: '11-12 digits',
                                    prefixIcon: const Icon(
                                      Icons.phone_outlined,
                                    ),
                                    fillColor: AppColors.secondary.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!_loading) _sendOtp();
                                  },
                                  validator: (v) {
                                    final value = (v ?? '').trim();
                                    if (value.isEmpty) {
                                      return 'Phone number is required';
                                    }
                                    if (!RegExp(
                                      r'^\d{11,12}$',
                                    ).hasMatch(value)) {
                                      return 'Phone must be 11-12 digits only';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 22),

                                // Error banner
                                if (_error != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.error.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.error.withValues(
                                          alpha: 0.25,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.error_outline,
                                          size: 18,
                                          color: AppColors.error,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _error!,
                                            style: tt.bodySmall?.copyWith(
                                              color: AppColors.error,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],

                                // CTA
                                SizedBox(
                                  height: 52,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: AppColors.roseGradient,
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.35,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: _loading ? null : _sendOtp,
                                        borderRadius: BorderRadius.circular(14),
                                        child: Center(
                                          child: _loading
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : Text(
                                                  'Send Verification Code',
                                                  style: tt.titleSmall
                                                      ?.copyWith(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Footer
                      Text(
                        'By continuing, you confirm you are a registered\nVivian Loyalty member.',
                        textAlign: TextAlign.center,
                        style: tt.bodySmall?.copyWith(
                          color: AppColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// OTP Verify Screen
// ═══════════════════════════════════════════════════════════════

class OtpVerifyScreen extends StatefulWidget {
  final String memberNumber;
  final String phone;
  final String initialOtpRef;
  final int? initialExpiresInSeconds;
  final String? initialDevOtp;
  final String? initialChannel;
  final String? initialDestination;

  const OtpVerifyScreen({
    super.key,
    required this.memberNumber,
    required this.phone,
    required this.initialOtpRef,
    this.initialExpiresInSeconds,
    this.initialDevOtp,
    this.initialChannel,
    this.initialDestination,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  final ApiService _api = ApiService();

  bool _loading = false;
  String? _error;
  String _otpRef = '';
  int? _expiresInSeconds;
  String _channel = 'email';
  String? _destination;
  int _emailInvalidAttempts = 0;

  @override
  void initState() {
    super.initState();
    _otpRef = widget.initialOtpRef;
    _expiresInSeconds = widget.initialExpiresInSeconds;
    final ch = (widget.initialChannel ?? '').trim().toLowerCase();
    if (ch == 'sms' || ch == 'phone') _channel = 'sms';
    _destination = widget.initialDestination;
    final devOtp = widget.initialDevOtp;
    if (devOtp != null && devOtp.trim().isNotEmpty) {
      _otpController.text = devOtp.trim();
    }
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _resendOtp() async {
    setState(() {
      _error = null;
      _loading = true;
    });

    final res = await _api.requestOtp(
      memberNumber: widget.memberNumber,
      phone: widget.phone,
      channel: _channel,
    );

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = res.success ? null : (res.message ?? 'Failed to resend OTP');
      final newRef = res.data?.otpRef;
      if (res.success && newRef != null && newRef.trim().isNotEmpty) {
        _otpRef = newRef;
        _expiresInSeconds = res.data?.expiresInSeconds;
        final nc = (res.data?.channel ?? '').trim().toLowerCase();
        if (nc == 'sms' || nc == 'phone') {
          _channel = 'sms';
        } else if (nc == 'email' || nc == 'mail') {
          _channel = 'email';
        }
        _destination = res.data?.destination;
      }
      final devOtp = res.data?.devOtp;
      if (devOtp != null && devOtp.trim().isNotEmpty) {
        _otpController.text = devOtp.trim();
      }
    });
  }

  Future<void> _verify() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final res = await _api.login(
      memberNumber: widget.memberNumber,
      phone: widget.phone,
      otpRef: _otpRef,
      otpCode: _otpController.text.trim(),
    );

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = res.success ? null : (res.message ?? 'Login failed');
    });

    if (!res.success && _channel == 'email') {
      final isInvalid =
          (res.error ?? '').trim() == 'otp_invalid' ||
          (res.message ?? '').toLowerCase().contains('invalid otp');
      if (isInvalid) setState(() => _emailInvalidAttempts += 1);
    }

    if (res.success) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    final expiresMins = _expiresInSeconds == null
        ? null
        : ((_expiresInSeconds! / 60).ceil());
    final dest = (_destination ?? '').trim();
    final baseSubtitle = _channel == 'email'
        ? (dest.isNotEmpty
              ? 'We sent a 6-digit code to $dest.'
              : 'We sent a 6-digit code to your email.')
        : 'We sent a 6-digit code to your phone.';
    final subtitle = expiresMins == null
        ? baseSubtitle
        : '$baseSubtitle Expires in ~$expiresMins min.';

    final showSmsAlt = _channel == 'email' && _emailInvalidAttempts >= 3;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _channel == 'email' ? 'Email Verification' : 'Phone Verification',
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Header icon ──
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              _channel == 'email'
                                  ? Icons.mark_email_read_rounded
                                  : Icons.sms_rounded,
                              size: 28,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Enter verification code',
                          style: tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: tt.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── OTP field ──
                        TextFormField(
                          controller: _otpController,
                          enabled: !_loading,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          textAlign: TextAlign.center,
                          style: tt.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 8,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          decoration: const InputDecoration(
                            hintText: '000000',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (!_loading) _verify();
                          },
                          validator: (v) {
                            final val = (v ?? '').trim();
                            if (val.isEmpty) return 'OTP code is required';
                            if (!RegExp(r'^\d{6}$').hasMatch(val)) {
                              return 'OTP must be 6 digits';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // ── Error ──
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.error.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: tt.bodySmall?.copyWith(
                                      color: AppColors.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // ── Verify ──
                        SizedBox(
                          height: 52,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: AppColors.roseGradient,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _loading ? null : _verify,
                                borderRadius: BorderRadius.circular(14),
                                child: Center(
                                  child: _loading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          'Verify & Sign In',
                                          style: tt.titleSmall?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ── Resend ──
                        OutlinedButton(
                          onPressed: _loading ? null : _resendOtp,
                          child: const Text('Resend Code'),
                        ),

                        // ── SMS alternative ──
                        if (showSmsAlt) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _loading
                                ? null
                                : () async {
                                    setState(() {
                                      _error = null;
                                      _loading = true;
                                    });

                                    final res = await _api.requestOtp(
                                      memberNumber: widget.memberNumber,
                                      phone: widget.phone,
                                      channel: 'sms',
                                    );

                                    if (!mounted) return;
                                    setState(() {
                                      _loading = false;
                                      _error = res.success
                                          ? null
                                          : (res.message ??
                                                'Failed to send phone code');
                                      final newRef = res.data?.otpRef;
                                      if (res.success &&
                                          newRef != null &&
                                          newRef.trim().isNotEmpty) {
                                        _otpRef = newRef;
                                        _expiresInSeconds =
                                            res.data?.expiresInSeconds;
                                        _channel = 'sms';
                                        _destination = null;
                                      }
                                    });
                                  },
                            icon: const Icon(Icons.sms_outlined, size: 18),
                            label: const Text('Use Phone Verification'),
                          ),
                        ],

                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Change member details'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
