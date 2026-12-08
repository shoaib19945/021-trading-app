import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/quote.dart';

/// Rebuilds [builder] whenever [quote] ticks and briefly tints the background
/// green or red depending on the direction of the move.
class FlashOnTick extends StatefulWidget {
  const FlashOnTick({super.key, required this.quote, required this.builder});

  final ValueListenable<Quote> quote;
  final Widget Function(BuildContext context, Quote quote) builder;

  @override
  State<FlashOnTick> createState() => _FlashOnTickState();
}

class _FlashOnTickState extends State<FlashOnTick> with SingleTickerProviderStateMixin {
  late final AnimationController _flash =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 450), value: 1);
  late Quote _last = widget.quote.value;
  Color _tint = Colors.transparent;

  @override
  void initState() {
    super.initState();
    widget.quote.addListener(_onTick);
  }

  @override
  void didUpdateWidget(FlashOnTick old) {
    super.didUpdateWidget(old);
    if (old.quote != widget.quote) {
      // Row was rebound to another symbol (e.g. after reorder): reset, no flash.
      old.quote.removeListener(_onTick);
      widget.quote.addListener(_onTick);
      _last = widget.quote.value;
      _flash.value = 1;
    }
  }

  void _onTick() {
    final next = widget.quote.value;
    final diff = next.ltp.compareTo(_last.ltp);
    _last = next;
    if (diff == 0) return;
    _tint = diff > 0 ? AppColors.up : AppColors.down;
    _flash.forward(from: 0);
  }

  @override
  void dispose() {
    widget.quote.removeListener(_onTick);
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) {
        final alpha = (1 - _flash.value) * 0.16;
        return ColoredBox(
          color: alpha == 0 ? Colors.transparent : _tint.withValues(alpha: alpha),
          child: child,
        );
      },
      child: ValueListenableBuilder<Quote>(
        valueListenable: widget.quote,
        builder: (context, q, _) => widget.builder(context, q),
      ),
    );
  }
}
