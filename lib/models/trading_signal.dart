// ─── Signal Model ─────────────────────────────────────────────────────────────
class TradingSignal {
  final String pair;
  final SignalDirection direction;
  final double entryPrice;
  final double takeProfit;
  final double stopLoss;
  final double riskReward;
  final int confidence; // 0-100
  final String timeframe;
  final String reasoning;
  final List<String> indicators;
  final DateTime timestamp;

  TradingSignal({
    required this.pair,
    required this.direction,
    required this.entryPrice,
    required this.takeProfit,
    required this.stopLoss,
    required this.riskReward,
    required this.confidence,
    required this.timeframe,
    required this.reasoning,
    required this.indicators,
    required this.timestamp,
  });

  double get pips {
    if (direction == SignalDirection.buy) {
      return (takeProfit - entryPrice) * 10000;
    } else {
      return (entryPrice - takeProfit) * 10000;
    }
  }

  factory TradingSignal.fromJson(Map<String, dynamic> json) {
    return TradingSignal(
      pair: json['pair'],
      direction: json['direction'] == 'BUY'
          ? SignalDirection.buy
          : SignalDirection.sell,
      entryPrice: (json['entry_price'] as num).toDouble(),
      takeProfit: (json['take_profit'] as num).toDouble(),
      stopLoss: (json['stop_loss'] as num).toDouble(),
      riskReward: (json['risk_reward'] as num).toDouble(),
      confidence: json['confidence'] as int,
      timeframe: json['timeframe'],
      reasoning: json['reasoning'],
      indicators: List<String>.from(json['indicators'] ?? []),
      timestamp: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'pair': pair,
    'direction': direction.name.toUpperCase(),
    'entry_price': entryPrice,
    'take_profit': takeProfit,
    'stop_loss': stopLoss,
    'risk_reward': riskReward,
    'confidence': confidence,
    'timeframe': timeframe,
    'reasoning': reasoning,
    'indicators': indicators,
    'timestamp': timestamp.toIso8601String(),
  };
}

enum SignalDirection { buy, sell }

// ─── Market Data Model ────────────────────────────────────────────────────────
class MarketData {
  final String pair;
  final double bid;
  final double ask;
  final double spread;
  final double change24h;
  final double high24h;
  final double low24h;
  final DateTime lastUpdate;
  /// true = données réelles Twelve Data, false = simulées
  final bool isLive;

  MarketData({
    required this.pair,
    required this.bid,
    required this.ask,
    required this.spread,
    required this.change24h,
    required this.high24h,
    required this.low24h,
    required this.lastUpdate,
    this.isLive = false,
  });

  double get mid => (bid + ask) / 2;

  /// Fallback simulé (utilisé si Twelve Data non configuré ou erreur réseau)
  factory MarketData.simulated(String pair) {
    const baseRates = {
      'EUR/USD': 1.0850,
      'GBP/USD': 1.2650,
      'USD/JPY': 149.50,
      'USD/CHF': 0.8920,
      'AUD/USD': 0.6580,
      'USD/CAD': 1.3640,
      'NZD/USD': 0.6050,
      'EUR/GBP': 0.8580,
      'EUR/JPY': 161.50,
      'GBP/JPY': 189.20,
      'CHF/JPY': 167.60,
      'AUD/JPY': 98.40,
      'EUR/AUD': 1.6490,
      'GBP/AUD': 1.9200,
    };
    final base = baseRates[pair] ?? 1.0;
    final variation = base * 0.0005;
    final bid = base - variation;
    final ask = base + variation;
    return MarketData(
      pair: pair,
      bid: bid,
      ask: ask,
      spread: (ask - bid) * 10000,
      change24h: (base * 0.002) * (DateTime.now().millisecond.isEven ? 1 : -1),
      high24h: base * 1.003,
      low24h: base * 0.997,
      lastUpdate: DateTime.now(),
      isLive: false,
    );
  }
}

// ─── Indicator Data ───────────────────────────────────────────────────────────
class IndicatorData {
  final double rsi;
  final double macd;
  final double macdSignal;
  final double macdHistogram;
  final double ema20;
  final double ema50;
  final double ema200;
  final double upperBB;
  final double middleBB;
  final double lowerBB;
  final double atr;
  final String trend;

  IndicatorData({
    required this.rsi,
    required this.macd,
    required this.macdSignal,
    required this.macdHistogram,
    required this.ema20,
    required this.ema50,
    required this.ema200,
    required this.upperBB,
    required this.middleBB,
    required this.lowerBB,
    required this.atr,
    required this.trend,
  });
}

// ─── Forex Pairs ─────────────────────────────────────────────────────────────
class ForexPairs {
  static const List<String> majors = [
    'EUR/USD', 'GBP/USD', 'USD/JPY', 'USD/CHF',
    'AUD/USD', 'USD/CAD', 'NZD/USD',
  ];
  static const List<String> minors = [
    'EUR/GBP', 'EUR/JPY', 'GBP/JPY', 'CHF/JPY',
    'AUD/JPY', 'EUR/AUD', 'GBP/AUD',
  ];
  static const List<String> timeframes = [
    'M5', 'M15', 'M30', 'H1', 'H4', 'D1',
  ];
}
