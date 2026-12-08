import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/order.dart';
import '../../data/models/quote.dart';
import '../../data/order_rules.dart';
import '../../data/portfolio_repository.dart';
import '../../data/providers.dart';
import '../../data/stocks.dart';
import 'order_confirmation_screen.dart';

Future<void> openOrderTicket(BuildContext context, String symbol, {OrderSide side = OrderSide.buy}) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side)),
  );
}

class OrderTicketScreen extends ConsumerStatefulWidget {
  const OrderTicketScreen({super.key, required this.symbol, this.initialSide = OrderSide.buy});

  final String symbol;
  final OrderSide initialSide;

  @override
  ConsumerState<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends ConsumerState<OrderTicketScreen> {
  late OrderSide _side = widget.initialSide;
  final _qtyController = TextEditingController(text: '1');
  String? _submitError;
  bool _touched = false;

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  Color get _sideColor => _side == OrderSide.buy ? AppColors.buy : AppColors.sell;

  void _setQty(int qty) {
    final clamped = qty.clamp(1, kMaxOrderQuantity);
    _qtyController.text = '$clamped';
    _qtyController.selection = TextSelection.collapsed(offset: _qtyController.text.length);
    setState(() {
      _touched = true;
      _submitError = null;
    });
  }

  void _step(int delta) {
    final current = int.tryParse(_qtyController.text.trim()) ?? 0;
    _setQty(current + delta);
  }

  void _submit(int quantity) {
    FocusScope.of(context).unfocus();
    try {
      final result = ref
          .read(portfolioProvider.notifier)
          .placeOrder(symbol: widget.symbol, side: _side, quantity: quantity);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OrderConfirmationScreen(result: result)),
      );
    } on OrderRejected catch (e) {
      setState(() => _submitError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isKnownSymbol(widget.symbol)) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Unknown stock')));
    }
    final feed = ref.watch(marketFeedProvider);
    final portfolio = ref.watch(portfolioProvider);
    final held = portfolio.heldQuantity(widget.symbol);
    final parsed = parseQuantity(_qtyController.text);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _sideColor,
        foregroundColor: Colors.white,
        titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
        title: Text('${_side.label} ${widget.symbol}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(30),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ValueListenableBuilder<Quote>(
                valueListenable: feed.watch(widget.symbol),
                builder: (context, q, _) => Text(
                  'NSE  ·  ₹${formatAmount(q.ltp)}  ${formatAmount(q.change, signed: true)} (${formatPercent(q.changePercent)})',
                  style: numStyle.copyWith(color: Colors.white.withValues(alpha: 0.92), fontSize: 12.5),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<Quote>(
          valueListenable: feed.watch(widget.symbol),
          builder: (context, q, _) {
            final value = parsed.isValid ? q.ltp * Decimal.fromInt(parsed.value!) : null;
            final ruleError = parsed.isValid
                ? checkOrder(
                    side: _side,
                    quantity: parsed.value!,
                    price: q.ltp,
                    balance: portfolio.balance,
                    heldQuantity: held,
                  )
                : null;
            final inlineError = parsed.error ?? ruleError;
            final canSubmit = inlineError == null;

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    children: [
                      _SideToggle(
                        side: _side,
                        onChanged: (s) => setState(() {
                          _side = s;
                          _submitError = null;
                        }),
                      ),
                      const SizedBox(height: 20),
                      _QuantityField(
                        controller: _qtyController,
                        error: (_touched || _qtyController.text.isNotEmpty) ? inlineError : null,
                        color: _sideColor,
                        onChanged: (_) => setState(() {
                          _touched = true;
                          _submitError = null;
                        }),
                        onStep: _step,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final qty in const [1, 5, 10, 25])
                            _QuickChip(label: '+$qty', onTap: () => _step(qty)),
                          if (_side == OrderSide.sell && held > 0)
                            _QuickChip(label: 'All ($held)', onTap: () => _setQty(held)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            _InfoRow(label: 'Order type', value: 'Market'),
                            _InfoRow(label: 'Live LTP', value: '₹${formatAmount(q.ltp)}'),
                            _InfoRow(
                              label: 'Estimated value',
                              value: value == null ? '—' : formatRupee(value),
                              strong: true,
                            ),
                            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
                            _InfoRow(label: 'Available margin', value: formatRupee(portfolio.balance)),
                            _InfoRow(label: 'Current holding', value: '${formatQty(held)} shares'),
                          ],
                        ),
                      ),
                      if (_submitError != null) ...[
                        const SizedBox(height: 14),
                        _ErrorBanner(message: _submitError!),
                      ],
                    ],
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.divider)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _sideColor,
                        disabledBackgroundColor: _sideColor.withValues(alpha: 0.35),
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      onPressed: canSubmit ? () => _submit(parsed.value!) : null,
                      child: Text(
                        parsed.isValid ? '${_side.label} ${formatQty(parsed.value!)} @ MARKET' : _side.label,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.4),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.side, required this.onChanged});
  final OrderSide side;
  final ValueChanged<OrderSide> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(OrderSide s, Color color) {
      final selected = s == side;
      return Expanded(
        child: InkWell(
          onTap: () => onChanged(s),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? color : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              s.label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.secondary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [option(OrderSide.buy, AppColors.buy), option(OrderSide.sell, AppColors.sell)]),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: numStyle.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.secondary),
        ),
      ),
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    required this.controller,
    required this.error,
    required this.color,
    required this.onChanged,
    required this.onStep,
  });

  final TextEditingController controller;
  final String? error;
  final Color color;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quantity', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.secondary)),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const Key('qtyField'),
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                style: numStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
                cursorColor: color,
                decoration: InputDecoration(
                  errorText: error,
                  errorMaxLines: 2,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                    borderSide: BorderSide(color: color, width: 1.5),
                  ),
                ),
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: 8),
            _StepButton(icon: Icons.remove, onTap: () => onStep(-1)),
            const SizedBox(width: 6),
            _StepButton(icon: Icons.add, onTap: () => onStep(1)),
          ],
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Icon(icon, size: 18, color: AppColors.text),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const Spacer(),
          Text(
            value,
            style: numStyle.copyWith(
              fontSize: strong ? 15 : 13.5,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.sell.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.sell.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text('Order rejected: $message', style: const TextStyle(color: AppColors.sell, fontSize: 13)),
    );
  }
}
