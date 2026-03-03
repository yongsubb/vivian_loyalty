import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/loyalty_member.dart';
import '../theme/app_colors.dart';

class VirtualCardScreen extends StatelessWidget {
  final LoyaltyMember member;
  const VirtualCardScreen({super.key, required this.member});

  String _masked(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return '';
    final end = v.length >= 4 ? v.substring(v.length - 4) : v;
    return '•••• •••• •••• ${end.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Virtual Card')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _FlipQrVirtualCard(
              member: member,
              maskedNumber: _masked(member.cardBarcode),
              code: member.cardBarcode,
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: cs.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'How to use',
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tap the card to flip and reveal your QR code. '
                      'Present the QR code to the cashier during checkout '
                      'so it can be scanned to apply your loyalty discount '
                      'and track your points.',
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Flip Card
// ═══════════════════════════════════════════════════════════════

class _FlipQrVirtualCard extends StatefulWidget {
  final LoyaltyMember member;
  final String maskedNumber;
  final String code;

  const _FlipQrVirtualCard({
    required this.member,
    required this.maskedNumber,
    required this.code,
  });

  @override
  State<_FlipQrVirtualCard> createState() => _FlipQrVirtualCardState();
}

class _FlipQrVirtualCardState extends State<_FlipQrVirtualCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _t;
  bool _showBack = false;

  static const int _silverMin = 100;
  static const int _goldMin = 500;
  static const int _platinumMin = 1000;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _t = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_controller.isAnimating) return;
    setState(() => _showBack = !_showBack);
    if (_showBack) {
      _controller.forward(from: 0);
    } else {
      _controller.reverse(from: 1);
    }
  }

  Future<void> _openQrDialog() async {
    final code = widget.code;
    if (code.trim().isEmpty) return;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Scan QR',
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: QrImageView(data: code),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                code,
                textAlign: TextAlign.center,
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _tierKey() {
    final pts = widget.member.lifetimePoints;
    if (pts >= _platinumMin) return 'platinum';
    if (pts >= _goldMin) return 'gold';
    if (pts >= _silverMin) return 'silver';
    return 'bronze';
  }

  LinearGradient _tierGradient() {
    switch (_tierKey()) {
      case 'silver':
        return const LinearGradient(
          colors: [Color(0xFF9E9E9E), Color(0xFF616161)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'gold':
        return AppColors.goldGradient;
      case 'platinum':
        return const LinearGradient(
          colors: [Color(0xFF8D6E63), Color(0xFF5D4037)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default: // bronze
        return const LinearGradient(
          colors: [Color(0xFFB8923D), Color(0xFFD4B86A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final key = _tierKey();
    final tierLabel = key.toUpperCase();
    final name = (member.customerName ?? 'Member').toString().toUpperCase();
    final memberNo = member.memberNumber.toString();
    final borderRadius = BorderRadius.circular(24);

    return Semantics(
      button: true,
      label: 'Virtual loyalty card. Tap to flip and show QR.',
      child: InkWell(
        onTap: _toggle,
        borderRadius: borderRadius,
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final angle = math.pi * _t.value;
            final showBack = _t.value > 0.5;

            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(angle),
              child: ClipRRect(
                borderRadius: borderRadius,
                child: Container(
                  height: 230,
                  decoration: BoxDecoration(
                    gradient: _tierGradient(),
                    borderRadius: borderRadius,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.20),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Glass overlay
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withValues(alpha: 0.45),
                                Colors.black.withValues(alpha: 0.15),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                      ),
                      // Decorative circle
                      Positioned(
                        right: -30,
                        top: -40,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(22),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Front
                            IgnorePointer(
                              ignoring: showBack,
                              child: Opacity(
                                opacity: showBack ? 0.0 : 1.0,
                                child: _CardFront(
                                  tierLabel: tierLabel,
                                  maskedNumber: widget.maskedNumber,
                                  name: name,
                                  memberNo: memberNo,
                                ),
                              ),
                            ),
                            // Back
                            IgnorePointer(
                              ignoring: !showBack,
                              child: Opacity(
                                opacity: showBack ? 1.0 : 0.0,
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..rotateY(math.pi),
                                  child: _CardBack(
                                    tierLabel: tierLabel,
                                    code: widget.code,
                                    onTapQr: _openQrDialog,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Card Front
// ═══════════════════════════════════════════════════════════════

class _CardFront extends StatelessWidget {
  final String tierLabel;
  final String maskedNumber;
  final String name;
  final String memberNo;

  const _CardFront({
    required this.tierLabel,
    required this.maskedNumber,
    required this.name,
    required this.memberNo,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top row
        Row(
          children: [
            Expanded(
              child: Text(
                'VIVIAN LOYALTY',
                style: tt.labelLarge?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: Text(
                tierLabel,
                style: tt.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        const Spacer(),

        // Card number
        Text(
          maskedNumber,
          style: tt.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 16),

        // Member info
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MEMBER',
                    style: tt.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.6),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'ID',
                  style: tt.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  memberNo,
                  style: tt.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.bottomRight,
          child: Text(
            'Tap to show QR',
            style: tt.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Card Back
// ═══════════════════════════════════════════════════════════════

class _CardBack extends StatelessWidget {
  final String tierLabel;
  final String code;
  final VoidCallback onTapQr;

  const _CardBack({
    required this.tierLabel,
    required this.code,
    required this.onTapQr,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    final short = code.length <= 20
        ? code
        : '${code.substring(0, 10)}…${code.substring(code.length - 6)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            Icon(
              Icons.qr_code_2_rounded,
              size: 20,
              color: Colors.white.withValues(alpha: 0.9),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'SCAN TO EARN',
                style: tt.labelLarge?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: Text(
                tierLabel,
                style: tt.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Show this QR at checkout',
          style: tt.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 10),

        // QR code
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170, maxHeight: 170),
              child: AspectRatio(
                aspectRatio: 1,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTapQr,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: QrImageView(data: code),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 4),
        Text(
          short,
          style: tt.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.8),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.bottomRight,
          child: Text(
            'Tap to hide',
            style: tt.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ),
      ],
    );
  }
}
