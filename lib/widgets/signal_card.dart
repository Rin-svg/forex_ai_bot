import 'package:flutter/material.dart';
import '../main.dart';
import '../models/trading_signal.dart';

class SignalCard extends StatelessWidget {
  final TradingSignal signal;
  final bool compact;

  const SignalCard({super.key, required this.signal, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final isBuy = signal.direction == SignalDirection.buy;
    final dirColor = isBuy ? AppTheme.bullish : AppTheme.bearish;
    final dirLabel = isBuy ? 'BUY' : 'SELL';
    final dirIcon = isBuy ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: dirColor.withOpacity(0.35)),
        boxShadow: [
          BoxShadow(color: dirColor.withOpacity(0.05), blurRadius: 12, spreadRadius: 1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(dirColor, dirLabel, dirIcon),
          const SizedBox(height: 12),
          _buildPriceRow(),
          if (!compact) ...[
            const SizedBox(height: 12),
            const Divider(color: AppTheme.borderColor, height: 1),
            const SizedBox(height: 12),
            _buildMetaRow(),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(Color dirColor, String label, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: dirColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: dirColor.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: dirColor, size: 14),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(
                color: dirColor, fontSize: 12,
                fontWeight: FontWeight.w700, letterSpacing: 1.5,
              )),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(signal.pair, style: const TextStyle(
          color: AppTheme.textPrim, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.bgLift,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(signal.timeframe, style: const TextStyle(
            color: AppTheme.textMuted, fontSize: 9, letterSpacing: 1)),
        ),
        const Spacer(),
        _confidenceBadge(),
      ],
    );
  }

  Widget _confidenceBadge() {
    final conf = signal.confidence;
    Color col;
    if (conf >= 75) col = AppTheme.bullish;
    else if (conf >= 55) col = AppTheme.warning;
    else col = AppTheme.bearish;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('$conf%', style: TextStyle(
          color: col, fontSize: 15, fontWeight: FontWeight.w700)),
        Text('confiance', style: const TextStyle(
          color: AppTheme.textMuted, fontSize: 8, letterSpacing: 1)),
      ],
    );
  }

  Widget _buildPriceRow() {
    return Row(
      children: [
        _priceBox('ENTRÉE', signal.entryPrice, AppTheme.textPrim),
        _divider(),
        _priceBox('TP', signal.takeProfit, AppTheme.bullish),
        _divider(),
        _priceBox('SL', signal.stopLoss, AppTheme.bearish),
        _divider(),
        _priceBox('R:R', null, AppTheme.accent, rr: signal.riskReward),
      ],
    );
  }

  Widget _priceBox(String label, double? price, Color color, {double? rr}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(
            fontSize: 8, color: AppTheme.textMuted, letterSpacing: 1.5)),
          const SizedBox(height: 3),
          Text(
            rr != null ? '1:${rr.toStringAsFixed(1)}' : _formatPrice(price!),
            style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
    width: 1, height: 28,
    color: AppTheme.borderColor,
    margin: const EdgeInsets.symmetric(horizontal: 4),
  );

  Widget _buildMetaRow() {
    return Row(
      children: [
        Icon(Icons.access_time_rounded, color: AppTheme.textMuted, size: 12),
        const SizedBox(width: 4),
        Text(_formatTime(signal.timestamp),
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
        const Spacer(),
        Text('${signal.pips.toStringAsFixed(0)} pips potentiels',
            style: const TextStyle(color: AppTheme.textSec, fontSize: 10)),
      ],
    );
  }

  String _formatPrice(double price) {
    if (price >= 100) return price.toStringAsFixed(3);
    return price.toStringAsFixed(5);
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
