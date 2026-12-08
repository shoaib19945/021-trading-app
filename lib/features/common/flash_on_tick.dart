import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Briefly flashes [child]'s text color green or red when [ltp] moves,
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
      AnimationController(vsync: this, duration: const Duration(milliseconds: 280), value: 1);
  int _direction = 0;
  Color _tint = AppColors.text;

  @override
  void didUpdateWidget(FlashOnTick old) {
    super.didUpdateWidget(old);
    if (old.symbol != widget.symbol) {
      _direction = 0;
      _tint = AppColors.text;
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
        final color = _direction == 0
            ? AppColors.text
            : Color.lerp(_tint, AppColors.text, _flash.value)!;
        return Row(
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
            DefaultTextStyle.merge(
              style: TextStyle(color: color),
              child: child!,
            ),
          ],
        );
      },
      child: widget.child,
    );
  }
}
