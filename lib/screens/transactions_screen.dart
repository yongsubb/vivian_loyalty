import 'package:flutter/material.dart';

import '../models/loyalty_transaction.dart';
import '../services/api_service.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final ApiService _api = ApiService();
  bool _loading = true;
  String? _error;
  List<LoyaltyTransaction> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await _api.getTransactions(page: 1);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _items = res.data ?? const [];
      _error = res.success ? null : (res.message ?? 'Failed to load');
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Points History')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _buildError(cs, tt)
            : _items.isEmpty
            ? _buildEmpty(cs, tt)
            : _buildList(cs, tt),
      ),
    );
  }

  Widget _buildError(ColorScheme cs, TextTheme tt) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: cs.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_rounded,
                size: 28,
                color: cs.onErrorContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(ColorScheme cs, TextTheme tt) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 56,
            color: cs.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 14),
          Text(
            'No transactions yet',
            style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            'Your points history will appear here',
            style: tt.bodySmall?.copyWith(color: cs.outline),
          ),
        ],
      ),
    );
  }

  Widget _buildList(ColorScheme cs, TextTheme tt) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final t = _items[i];
          final isEarn = t.points >= 0;

          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: CircleAvatar(
                backgroundColor: isEarn
                    ? cs.primaryContainer
                    : cs.errorContainer,
                foregroundColor: isEarn
                    ? cs.onPrimaryContainer
                    : cs.onErrorContainer,
                radius: 22,
                child: Icon(
                  isEarn ? Icons.add_rounded : Icons.remove_rounded,
                  size: 22,
                ),
              ),
              title: Text(
                t.description ?? t.transactionType,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balance: ${t.balanceAfter}',
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  if (t.createdAt != null)
                    Text(
                      t.createdAt!,
                      style: tt.labelSmall?.copyWith(color: cs.outline),
                    ),
                ],
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isEarn ? cs.primaryContainer : cs.errorContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${isEarn ? '+' : ''}${t.points}',
                  style: tt.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isEarn ? cs.onPrimaryContainer : cs.onErrorContainer,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
