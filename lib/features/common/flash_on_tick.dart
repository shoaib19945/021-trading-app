import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Briefly tints a tight pill behind [child] green or red when [ltp] moves,
/// with a small directional arrow showing the last tick direction.
class FlashOnTick extends StatefulWidget {
  const FlashOnTick({
    super.key,
    required this.symbol,
    required this.ltp,
    required this.child,
  });

  final String symbol;
  final Decimal ltp;
  final Widget child;

  @override
  State<FlashOnTick> createState() => _FlashOnTickState();
}

class _FlashOnTickState extends State<FlashOnTick> with SingleTickerProviderStateMixin {
  late final AnimationController _flash =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 200), value: 1);
  int _direction = 0;
  Color _tint = Colors.transparent;

  @override
  void didUpdateWidget(FlashOnTick old) {
    super.didUpdateWidget(old);
    if (old.symbol != widget.symbol) {
      // Row was rebound to another symbol (e.g. after reorder): reset, no flash.
      _direction = 0;
      _flash.value = 1;
      return;
    }
    final diff = widget.ltp.compareTo(old.ltp);
    if (diff == 0) return;
    _direction = diff > 0 ? 1 : -1;
    _tint = diff > 0 ? AppColors.up : AppColors.down;
    _flash.forward(from: 0);
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) {
        final alpha = (1 - _flash.value) * 0.12;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: alpha == 0 ? Colors.transparent : _tint.withValues(alpha: alpha),
            borderRadius: const BorderRadius.all(Radius.circular(3)),
          ),
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              child: _direction == 0
                  ? null
                  : Icon(
                      _direction > 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                      size: 16,
                      color: _tint,
                    ),
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}
