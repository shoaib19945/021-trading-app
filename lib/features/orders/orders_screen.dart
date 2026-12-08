import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/order.dart';
import '../../data/portfolio_repository.dart';
import '../common/empty_state.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(portfolioProvider.select((p) => p.orders));
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: orders.isEmpty
          ? const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              message: 'Executed orders will be listed here.',
            )
          : ListView.separated(
              itemCount: orders.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) => _OrderRow(order: orders[i]),
            ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final color = order.side == OrderSide.buy ? AppColors.buy : AppColors.sell;
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(2)),
                child: Text(order.side.label, style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Text('${formatQty(order.quantity)} qty', style: numStyle.merge(small)),
              const Spacer(),
              Text(formatDateTime(order.placedAt), style: numStyle.merge(small)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(order.symbol, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
              const Spacer(),
              Text(formatRupee(order.value), style: numStyle.copyWith(fontSize: 14.5)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Text('MARKET', style: small),
              const Spacer(),
              Text('@ ${formatAmount(order.price)}', style: numStyle.merge(small)),
            ],
          ),
        ],
      ),
    );
  }
}
