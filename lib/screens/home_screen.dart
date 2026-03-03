import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/loyalty_member.dart';
import '../models/loyalty_transaction.dart';
import '../services/api_config.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import 'login_screen.dart';
import 'transactions_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();

  bool _loading = true;
  String? _error;
  LoyaltyMember? _member;

  bool _promoLoading = false;
  String? _promoError;
  List<Map<String, dynamic>> _promotions = const [];

  bool _rewardsLoading = false;
  String? _rewardsError;
  List<Map<String, dynamic>> _rewards = const [];

  bool _txLoading = false;
  String? _txError;
  List<LoyaltyTransaction> _recent = const [];

  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── Data loading ────────────────────────────────────────────

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final meRes = await _api.getMe();
    if (!mounted) return;

    if (!meRes.success || meRes.data == null) {
      setState(() {
        _loading = false;
        _member = null;
        _error = meRes.message ?? 'Failed to load profile';
      });
      return;
    }

    setState(() {
      _member = meRes.data;
      _loading = false;
    });

    await Future.wait([
      _loadPromotions(),
      _loadRewards(),
      _loadRecentActivity(),
    ]);
  }

  Future<void> _loadPromotions() async {
    if (!mounted) return;
    setState(() {
      _promoLoading = true;
      _promoError = null;
    });
    final res = await _api.getPromotions();
    if (!mounted) return;
    setState(() {
      _promoLoading = false;
      if (res.success) {
        _promotions = res.data ?? const [];
      } else {
        _promotions = const [];
        _promoError = res.message ?? 'Failed to load promotions';
      }
    });
  }

  Future<void> _loadRewards() async {
    if (!mounted) return;
    setState(() {
      _rewardsLoading = true;
      _rewardsError = null;
    });
    final res = await _api.getRewards();
    if (!mounted) return;
    setState(() {
      _rewardsLoading = false;
      if (res.success) {
        _rewards = res.data ?? const [];
      } else {
        _rewards = const [];
        _rewardsError = res.message ?? 'Failed to load rewards';
      }
    });
  }

  Future<void> _loadRecentActivity() async {
    if (!mounted) return;
    setState(() {
      _txLoading = true;
      _txError = null;
    });
    final res = await _api.getTransactions(page: 1);
    if (!mounted) return;
    setState(() {
      _txLoading = false;
      if (res.success) {
        final tx = res.data ?? const [];
        _recent = tx.length <= 5 ? tx : tx.take(5).toList(growable: false);
      } else {
        _recent = const [];
        _txError = res.message ?? 'Failed to load activity';
      }
    });
  }

  // ── Actions ─────────────────────────────────────────────────

  Future<void> _redeemReward(Map<String, dynamic> item) async {
    final productId = int.tryParse(item['id']?.toString() ?? '');
    if (productId == null) return;

    final memberNumber = _member?.memberNumber.toString().trim();
    final cardBarcode = _member?.cardBarcode.toString().trim();
    if (cardBarcode == null || cardBarcode.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Member card barcode not found')),
      );
      return;
    }

    final name = item['name']?.toString() ?? 'Reward';
    final pointsCost = int.tryParse(item['points_cost']?.toString() ?? '') ?? 0;

    final qrPayload =
        'reward:${jsonEncode({'type': 'reward_redeem', 'card_barcode': cardBarcode, 'member_number': memberNumber, 'product_id': productId, 'quantity': 1})}';

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Redeem Reward'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Show this QR to the cashier to redeem:',
              style: tt.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '"$name"',
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              '$pointsCost points',
              style: tt.bodySmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 200,
              height: 200,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: QrImageView(data: qrPayload),
            ),
            const SizedBox(height: 12),
            Text(
              'Keep this screen open while scanning.',
              style: tt.bodySmall?.copyWith(color: cs.outline),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await _api.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _confirmAndLogout() async {
    final cs = Theme.of(context).colorScheme;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.logout_rounded, color: cs.error),
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to verify your identity again to sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (shouldLogout != true) return;
    await _logout();
  }

  void _showVirtualCard() {
    final member = _member;
    if (member == null) return;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Virtual Card',
      barrierColor: Colors.black.withValues(alpha: 0.65),
      transitionDuration: const Duration(milliseconds: 400),
      transitionBuilder: (ctx, anim, secondaryAnim, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return ScaleTransition(
          scale: Tween<double>(begin: 0.7, end: 1.0).animate(curved),
          child: FadeTransition(opacity: anim, child: child),
        );
      },
      pageBuilder: (ctx, anim, secondaryAnim) {
        return _VirtualCardPopup(member: member);
      },
    );
  }

  // ── UI ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final member = _member;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F5),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    if (_error != null || member == null)
                      _ErrorState(
                        message: _error ?? 'Failed to load',
                        onRetry: _load,
                      )
                    else ...[
                      // ── Tall gradient header with logo + tabs ──
                      _GradientHeader(
                        member: member,
                        selectedTab: _selectedTab,
                        onTabChanged: (i) => setState(() => _selectedTab = i),
                        onReload: _load,
                        onLogout: _confirmAndLogout,
                        onCopyId: () async {
                          await Clipboard.setData(
                            ClipboardData(text: member.memberNumber.toString()),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Account number copied'),
                            ),
                          );
                        },
                      ),

                      // ── YOUR BALANCE section ──
                      _BalanceSection(member: member),

                      const SizedBox(height: 16),

                      // ── Tab content ──
                      if (_selectedTab == 0) ...[
                        // HOME tab
                        _RewardsCard(
                          loading: _rewardsLoading,
                          error: _rewardsError,
                          items: _rewards,
                          memberPoints: member.currentPoints,
                          onRedeem: _redeemReward,
                        ),
                        const SizedBox(height: 16),
                        _GetExtraPointsCard(
                          loading: _promoLoading,
                          error: _promoError,
                          items: _promotions,
                        ),
                        const SizedBox(height: 16),
                        _RecentActivityCard(
                          loading: _txLoading,
                          error: _txError,
                          items: _recent,
                          onViewAll: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TransactionsScreen(),
                            ),
                          ),
                        ),
                      ] else if (_selectedTab == 1) ...[
                        // REWARDS tab
                        _RewardsCard(
                          loading: _rewardsLoading,
                          error: _rewardsError,
                          items: _rewards,
                          memberPoints: member.currentPoints,
                          onRedeem: _redeemReward,
                          showAll: true,
                        ),
                      ] else if (_selectedTab == 2) ...[
                        // ACTIVITY tab
                        _RecentActivityCard(
                          loading: _txLoading,
                          error: _txError,
                          items: _recent,
                          onViewAll: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TransactionsScreen(),
                            ),
                          ),
                        ),
                      ] else ...[
                        // SETTINGS tab
                        _SettingsCard(
                          member: member,
                          onLogout: _confirmAndLogout,
                          onCopyId: () async {
                            await Clipboard.setData(
                              ClipboardData(
                                text: member.memberNumber.toString(),
                              ),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Account number copied'),
                              ),
                            );
                          },
                        ),
                      ],

                      // Extra bottom space for FAB
                      const SizedBox(height: 100),
                    ],
                  ],
                ),
              ),
        floatingActionButton: member != null
            ? _VirtualCardFAB(onTap: _showVirtualCard)
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Gradient Header (tall, centered logo, tab nav)
// ═══════════════════════════════════════════════════════════════

class _GradientHeader extends StatelessWidget {
  final LoyaltyMember member;
  final int selectedTab;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onReload;
  final VoidCallback onLogout;
  final VoidCallback onCopyId;

  const _GradientHeader({
    required this.member,
    required this.selectedTab,
    required this.onTabChanged,
    required this.onReload,
    required this.onLogout,
    required this.onCopyId,
  });

  static const _tabs = ['HOME', 'REWARDS', 'ACTIVITY', 'SETTINGS'];

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF8A4B8), AppColors.primary],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          SizedBox(height: topPad + 8),

          // Top bar: member info + logout
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: onCopyId,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            (member.customerName ?? 'M')
                                .toString()
                                .substring(0, 1)
                                .toUpperCase(),
                            style: tt.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '#${member.memberNumber}',
                        style: tt.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Material(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onReload,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onLogout,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Centered store icon ──
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.20),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.diamond_rounded, size: 42, color: Colors.white),
            ),
          ),

          const SizedBox(height: 12),

          // ── Store name ──
          Text(
            'Vivian Cosmetics',
            style: tt.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 20),

          // ── Tab navigation ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final isSelected = i == selectedTab;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTabChanged(i),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            _tabs[i],
                            textAlign: TextAlign.center,
                            style: tt.labelSmall?.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.55),
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              letterSpacing: 0.5,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 2.5,
                          width: isSelected ? 32 : 0,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// YOUR BALANCE Section
// ═══════════════════════════════════════════════════════════════

class _BalanceSection extends StatelessWidget {
  final LoyaltyMember member;
  const _BalanceSection({required this.member});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final pts = member.currentPoints;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      color: Colors.white,
      child: Column(
        children: [
          Text(
            'YOUR BALANCE',
            style: tt.labelLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$pts',
            style: tt.displayLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 72,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'POINTS',
            style: tt.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Get 1 point with every purchase',
            style: tt.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Rewards Card (vertical list with progress rings)
// ═══════════════════════════════════════════════════════════════

class _RewardsCard extends StatelessWidget {
  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> items;
  final int memberPoints;
  final void Function(Map<String, dynamic> item) onRedeem;
  final bool showAll;

  const _RewardsCard({
    required this.loading,
    required this.error,
    required this.items,
    required this.memberPoints,
    required this.onRedeem,
    this.showAll = false,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final displayItems = showAll ? items : items.take(3).toList();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rewards',
            style: tt.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          if (loading)
            const _ShimmerPlaceholder()
          else if (error != null)
            _InlineMessage(message: error!, isError: true)
          else if (items.isEmpty)
            const _InlineMessage(message: 'No rewards available yet')
          else ...[
            ...displayItems.map((reward) {
              final name = reward['name']?.toString() ?? 'Reward';
              final pointsCost =
                  int.tryParse(reward['points_cost']?.toString() ?? '') ?? 0;
              final stock =
                  int.tryParse(reward['stock_quantity']?.toString() ?? '') ?? 0;
              final canRedeem =
                  stock > 0 && pointsCost > 0 && memberPoints >= pointsCost;
              final progress = pointsCost > 0
                  ? (memberPoints / pointsCost).clamp(0.0, 1.0)
                  : 0.0;
              final progressPct = (progress * 100).round();
              final imageUrl = reward['image_url']?.toString();
              final hasImage = imageUrl != null && imageUrl.trim().isNotEmpty;
              final fullImageUrl = hasImage
                  ? (imageUrl.startsWith('http')
                        ? imageUrl
                        : '${ApiConfig.baseUrl}$imageUrl')
                  : null;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _RewardListItem(
                  name: name,
                  pointsCost: pointsCost,
                  memberPoints: memberPoints,
                  progress: progress,
                  progressPct: progressPct,
                  canRedeem: canRedeem,
                  imageUrl: fullImageUrl,
                  onRedeem: () => onRedeem(reward),
                ),
              );
            }),
            if (!showAll && items.length > 3)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Show more  \u203A',
                    style: tt.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RewardListItem extends StatelessWidget {
  final String name;
  final int pointsCost;
  final int memberPoints;
  final double progress;
  final int progressPct;
  final bool canRedeem;
  final String? imageUrl;
  final VoidCallback onRedeem;

  const _RewardListItem({
    required this.name,
    required this.pointsCost,
    required this.memberPoints,
    required this.progress,
    required this.progressPct,
    required this.canRedeem,
    required this.imageUrl,
    required this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    // Circle color: green when complete, orange/coral when in progress
    final ringColor = canRedeem ? const Color(0xFF26A69A) : AppColors.primary;
    final ringBgColor = canRedeem
        ? const Color(0xFFB2DFDB)
        : AppColors.primary.withValues(alpha: 0.15);

    return InkWell(
      onTap: canRedeem ? onRedeem : null,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          // ── Progress ring with icon/percentage ──
          SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background ring
                SizedBox(
                  width: 52,
                  height: 52,
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: 4,
                    color: ringBgColor,
                  ),
                ),
                // Progress ring
                SizedBox(
                  width: 52,
                  height: 52,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 4,
                    color: ringColor,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                // Center content
                if (canRedeem)
                  _buildCenterIcon(imageUrl)
                else
                  Text(
                    '$progressPct%',
                    style: tt.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),

          // ── Name + subtitle ──
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  canRedeem
                      ? 'Claim it for $pointsCost points'
                      : '$memberPoints/$pointsCost points',
                  style: tt.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),

          // ── Lock icon if not redeemable ──
          if (!canRedeem)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(
                Icons.lock_rounded,
                size: 20,
                color: AppColors.textLight.withValues(alpha: 0.5),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCenterIcon(String? url) {
    if (url != null) {
      return ClipOval(
        child: SizedBox(
          width: 36,
          height: 36,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.card_giftcard_rounded,
              size: 22,
              color: Color(0xFF26A69A),
            ),
          ),
        ),
      );
    }
    return const Icon(
      Icons.card_giftcard_rounded,
      size: 22,
      color: Color(0xFF26A69A),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Get Extra Points Card
// ═══════════════════════════════════════════════════════════════

class _GetExtraPointsCard extends StatelessWidget {
  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> items;

  const _GetExtraPointsCard({
    required this.loading,
    required this.error,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Get extra points',
            style: tt.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          if (loading)
            const _ShimmerPlaceholder()
          else if (error != null)
            _InlineMessage(message: error!, isError: true)
          else if (items.isEmpty)
            const _InlineMessage(message: 'No promotions yet')
          else
            ...items.take(5).map((p) {
              final title = p['title']?.toString() ?? 'Promotion';
              final desc = (p['description']?.toString() ?? '').trim();
              // Extract bonus points from description or use defaults
              final bonusPts = _extractPoints(desc);

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: title + description
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (desc.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              desc,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Right: points badge
                    Column(
                      children: [
                        Text(
                          '+$bonusPts',
                          style: tt.titleMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'points',
                          style: tt.labelSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  int _extractPoints(String desc) {
    // Try to extract a number from the description
    final match = RegExp(
      r'(\d+)\s*(?:points|pts|bonus)',
      caseSensitive: false,
    ).firstMatch(desc);
    if (match != null) return int.tryParse(match.group(1)!) ?? 10;
    return 10; // default
  }
}

// ═══════════════════════════════════════════════════════════════
// Recent Activity Card
// ═══════════════════════════════════════════════════════════════

class _RecentActivityCard extends StatelessWidget {
  final bool loading;
  final String? error;
  final List<LoyaltyTransaction> items;
  final VoidCallback onViewAll;

  const _RecentActivityCard({
    required this.loading,
    required this.error,
    required this.items,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent Activity',
                  style: tt.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onViewAll,
                child: Text(
                  'See all  \u203A',
                  style: tt.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (error != null)
            _InlineMessage(message: error!, isError: true)
          else if (items.isEmpty)
            const _InlineMessage(message: 'No activity yet')
          else
            ...items.map((t) {
              final isEarn = t.points >= 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    // Icon circle
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isEarn
                            ? const Color(0xFF26A69A).withValues(alpha: 0.10)
                            : AppColors.error.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          isEarn ? Icons.add_rounded : Icons.remove_rounded,
                          size: 20,
                          color: isEarn
                              ? const Color(0xFF26A69A)
                              : AppColors.error,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.description ?? t.transactionType,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Balance: ${t.balanceAfter}',
                            style: tt.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Points badge
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${isEarn ? '+' : ''}${t.points}',
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: isEarn
                                ? const Color(0xFF26A69A)
                                : AppColors.error,
                          ),
                        ),
                        Text(
                          'points',
                          style: tt.labelSmall?.copyWith(
                            color: isEarn
                                ? const Color(0xFF26A69A)
                                : AppColors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Settings Card
// ═══════════════════════════════════════════════════════════════

class _SettingsCard extends StatelessWidget {
  final LoyaltyMember member;
  final VoidCallback onLogout;
  final VoidCallback onCopyId;

  const _SettingsCard({
    required this.member,
    required this.onLogout,
    required this.onCopyId,
  });

  static const int _silverMin = 100;
  static const int _goldMin = 500;
  static const int _platinumMin = 1000;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final tierPoints = member.lifetimePoints;
    final tierKey = tierPoints >= _platinumMin
        ? 'Platinum'
        : (tierPoints >= _goldMin
              ? 'Gold'
              : (tierPoints >= _silverMin ? 'Silver' : 'Bronze'));
    final discount = (member.discountPercent ?? 0).toStringAsFixed(0);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Account',
            style: tt.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          _settingRow(
            context,
            Icons.person_rounded,
            'Name',
            member.customerName ?? 'Member',
          ),
          const Divider(height: 24),
          _settingRow(
            context,
            Icons.phone_rounded,
            'Phone',
            member.customerPhone ?? '-',
          ),
          const Divider(height: 24),
          GestureDetector(
            onTap: onCopyId,
            child: _settingRow(
              context,
              Icons.badge_rounded,
              'Member ID',
              '#${member.memberNumber}',
            ),
          ),
          const Divider(height: 24),
          _settingRow(
            context,
            Icons.workspace_premium_rounded,
            'Tier',
            tierKey,
          ),
          const Divider(height: 24),
          _settingRow(context, Icons.percent_rounded, 'Discount', '$discount%'),
          const Divider(height: 24),
          _settingRow(
            context,
            Icons.star_rounded,
            'Lifetime Points',
            '${member.lifetimePoints}',
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Sign Out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Text(
          label,
          style: tt.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: tt.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Virtual Card FAB
// ═══════════════════════════════════════════════════════════════

class _VirtualCardFAB extends StatelessWidget {
  final VoidCallback onTap;
  const _VirtualCardFAB({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        gradient: AppColors.roseGradient,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.45),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const Center(
            child: Icon(
              Icons.credit_card_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Virtual Card Popup (with flip animation)
// ═══════════════════════════════════════════════════════════════

class _VirtualCardPopup extends StatelessWidget {
  final LoyaltyMember member;
  const _VirtualCardPopup({required this.member});

  String _masked(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return '';
    final end = v.length >= 4 ? v.substring(v.length - 4) : v;
    return '\u2022\u2022\u2022\u2022 \u2022\u2022\u2022\u2022 \u2022\u2022\u2022\u2022 ${end.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Close button
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Flip card
              _PopupFlipCard(
                member: member,
                maskedNumber: _masked(member.cardBarcode),
                code: member.cardBarcode,
              ),

              const SizedBox(height: 16),
              Text(
                'Tap card to flip',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Flip Card ───────────────────────────────────────────────

class _PopupFlipCard extends StatefulWidget {
  final LoyaltyMember member;
  final String maskedNumber;
  final String code;

  const _PopupFlipCard({
    required this.member,
    required this.maskedNumber,
    required this.code,
  });

  @override
  State<_PopupFlipCard> createState() => _PopupFlipCardState();
}

class _PopupFlipCardState extends State<_PopupFlipCard>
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
      default:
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

    return InkWell(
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
                      color: Colors.black.withValues(alpha: 0.30),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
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
                          // Front face
                          IgnorePointer(
                            ignoring: showBack,
                            child: Opacity(
                              opacity: showBack ? 0.0 : 1.0,
                              child: _PopupCardFront(
                                tierLabel: tierLabel,
                                maskedNumber: widget.maskedNumber,
                                name: name,
                                memberNo: memberNo,
                              ),
                            ),
                          ),
                          // Back face
                          IgnorePointer(
                            ignoring: !showBack,
                            child: Opacity(
                              opacity: showBack ? 1.0 : 0.0,
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()..rotateY(math.pi),
                                child: _PopupCardBack(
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
    );
  }
}

// ── Card Front ──────────────────────────────────────────────

class _PopupCardFront extends StatelessWidget {
  final String tierLabel;
  final String maskedNumber;
  final String name;
  final String memberNo;

  const _PopupCardFront({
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
        Text(
          maskedNumber,
          style: tt.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 16),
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

// ── Card Back ───────────────────────────────────────────────

class _PopupCardBack extends StatelessWidget {
  final String tierLabel;
  final String code;
  final VoidCallback onTapQr;

  const _PopupCardBack({
    required this.tierLabel,
    required this.code,
    required this.onTapQr,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    final short = code.length <= 20
        ? code
        : '${code.substring(0, 10)}\u2026${code.substring(code.length - 6)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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

// ═══════════════════════════════════════════════════════════════
// Error State
// ═══════════════════════════════════════════════════════════════

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: cs.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_rounded,
                size: 32,
                color: cs.onErrorContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Shared helpers
// ═══════════════════════════════════════════════════════════════

class _ShimmerPlaceholder extends StatelessWidget {
  const _ShimmerPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: List.generate(
          2,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              height: 56,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  final String message;
  final bool isError;
  const _InlineMessage({required this.message, this.isError = false});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: tt.bodySmall?.copyWith(
          color: isError ? AppColors.error : AppColors.textSecondary,
          fontWeight: isError ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}
