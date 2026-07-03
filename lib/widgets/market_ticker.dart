import 'package:flutter/material.dart';
import '../main.dart';
import '../models/trading_signal.dart';
import '../services/storage_service.dart';
import '../services/twelve_data_service.dart';

class MarketTickerCard extends StatefulWidget {
  final String pair;

  const MarketTickerCard({super.key, required this.pair});

  @override
  State<MarketTickerCard> createState() => _MarketTickerCardState();
}

class _MarketTickerCardState extends State<MarketTickerCard> {
  MarketData? _market;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchPrice();
  }

  Future<void> _fetchPrice() async {
    final tdKey = await StorageService().getTwelveDataKey();
    final service = TwelveDataService(apiKey: tdKey);
    final data = await service.fetchQuote(widget.pair);
    if (mounted) {
      setState(() {
        _market = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final market  = _market ?? MarketData.simulated(widget.pair);
    final isUp    = market.change24h >= 0;
    final color   = isUp ? AppTheme.bullish : AppTheme.bearish;
    final isJpy   = widget.pair.contains('JPY');

    return GestureDetector(
      onTap: _fetchPrice,
      child: Container(
        width: 120,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: market.isLive
                ? AppTheme.accent.withOpacity(0.3)
                : AppTheme.borderColor,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Text(widget.pair, style: const TextStyle(
                    fontSize: 9, color: AppTheme.textMuted, letterSpacing: 1)),
                const Spacer(),
                // Indicateur LIVE / DEMO
                if (!_loading)
                  Container(
                    width: 5, height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: market.isLive ? AppTheme.bullish : AppTheme.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            _loading
                ? Container(
                    width: 60, height: 13,
                    decoration: BoxDecoration(
                      color: AppTheme.bgLift,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  )
                : Text(
                    market.mid.toStringAsFixed(isJpy ? 3 : 5),
                    style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textPrim,
                        fontWeight: FontWeight.w700),
                  ),
            const SizedBox(height: 2),
            _loading
                ? Container(
                    width: 40, height: 10,
                    decoration: BoxDecoration(
                      color: AppTheme.bgLift,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  )
                : Row(
                    children: [
                      Icon(
                        isUp ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                        color: color, size: 14,
                      ),
                      Text(
                        '${(market.change24h / market.mid * 100).abs().toStringAsFixed(2)}%',
                        style: TextStyle(fontSize: 10, color: color),
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}
