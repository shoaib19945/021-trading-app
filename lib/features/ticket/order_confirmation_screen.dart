import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/order.dart';
import '../../data/portfolio_repository.dart';
import '../home/home_shell.dart';

class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.result});

  final OrderResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = result.order;
    final color = o.side == OrderSide.buy ? AppColors.buy : AppColors.sell;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Order placed')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(o.side.label,
                            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Text(o.symbol, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                      const Spacer(),
                      const Text('COMPLETE',
                          style: TextStyle(color: AppColors.up, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _Line('Quantity', formatQty(o.quantity)),
                  _Line('Avg. price', formatRupee(o.price)),
                  _Line('Order value', formatRupee(o.value)),
                  const Divider(height: 24),
                  _Line('Balance after order', formatRupee(result.balanceAfter)),
                  _Line('Order ID', o.id),
                  _Line('Time', formatDateTime(o.placedAt)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        ref.read(homeTabProvider.notifier).select(HomeTab.holdings);
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      },
                      child: const Text('View holdings'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
          const Spacer(),
          Text(value, style: numStyle.copyWith(fontSize: 13.5)),
        ],
      ),
    );
  }
}
