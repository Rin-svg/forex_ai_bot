import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/trading_signal.dart';

/// Service d'intégration Twelve Data API
/// Docs: https://twelvedata.com/docs
class TwelveDataService {
  static const String _baseUrl = 'https://api.twelvedata.com';

  final String apiKey;

  TwelveDataService({required this.apiKey});

  bool get isConfigured => apiKey.isNotEmpty && apiKey != 'YOUR_TWELVE_DATA_KEY';

  // ─── Convertir "EUR/USD" → "EUR/USD" (Twelve Data utilise le même format) ──
  String _formatSymbol(String pair) => pair.replaceAll('/', '/');

  // ─── Prix en temps réel (quote) ──────────────────────────────────────────
  Future<MarketData> fetchQuote(String pair) async {
    if (!isConfigured) return MarketData.simulated(pair);

    try {
      final symbol = _formatSymbol(pair);
      final uri = Uri.parse(
        '$_baseUrl/quote?symbol=$symbol&apikey=$apiKey',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (data['status'] == 'error' || data.containsKey('code')) {
        throw Exception(data['message'] ?? 'Erreur Twelve Data');
      }

      final close   = double.parse(data['close'].toString());
      final open    = double.parse(data['open'].toString());
      final high    = double.parse(data['high'].toString());
      final low     = double.parse(data['low'].toString());
      final change  = double.tryParse(data['change'].toString()) ?? 0.0;

      // Twelve Data /quote ne retourne pas bid/ask pour forex gratuit
      // On estime le spread typique selon la paire
      final spread = _typicalSpread(pair);
      final half   = spread / 2 / 10000;

      return MarketData(
        pair:       pair,
        bid:        close - half,
        ask:        close + half,
        spread:     spread,
        change24h:  change,
        high24h:    high,
        low24h:     low,
        lastUpdate: DateTime.now(),
        isLive:     true,
      );
    } catch (_) {
      // Fallback silencieux sur données simulées
      return MarketData.simulated(pair);
    }
  }

  // ─── Plusieurs quotes en un appel (batch) ────────────────────────────────
  Future<Map<String, MarketData>> fetchBatchQuotes(List<String> pairs) async {
    if (!isConfigured) {
      return {for (final p in pairs) p: MarketData.simulated(p)};
    }

    try {
      final symbols = pairs.map(_formatSymbol).join(',');
      final uri = Uri.parse(
        '$_baseUrl/quote?symbol=$symbols&apikey=$apiKey',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

      final raw = jsonDecode(response.body);
      final result = <String, MarketData>{};

      // Si une seule paire → objet simple ; si plusieurs → Map keyed by symbol
      if (raw is Map && raw.containsKey('close')) {
        // Réponse à paire unique encapsulée dans batch
        final pair = pairs.first;
        result[pair] = _parseQuoteMap(pair, raw as Map<String, dynamic>);
      } else if (raw is Map) {
        for (final entry in (raw as Map<String, dynamic>).entries) {
          final pairKey = entry.key.replaceAll('/', '/');
          // Retrouver la paire originale
          final originalPair = pairs.firstWhere(
            (p) => _formatSymbol(p) == pairKey,
            orElse: () => pairKey,
          );
          if (entry.value is Map) {
            result[originalPair] = _parseQuoteMap(
              originalPair,
              entry.value as Map<String, dynamic>,
            );
          }
        }
      }

      // Fallback pour les paires manquantes
      for (final p in pairs) {
        result.putIfAbsent(p, () => MarketData.simulated(p));
      }

      return result;
    } catch (_) {
      return {for (final p in pairs) p: MarketData.simulated(p)};
    }
  }

  MarketData _parseQuoteMap(String pair, Map<String, dynamic> data) {
    final close  = double.parse(data['close'].toString());
    final high   = double.parse(data['high'].toString());
    final low    = double.parse(data['low'].toString());
    final change = double.tryParse(data['change'].toString()) ?? 0.0;
    final spread = _typicalSpread(pair);
    final half   = spread / 2 / 10000;

    return MarketData(
      pair:       pair,
      bid:        close - half,
      ask:        close + half,
      spread:     spread,
      change24h:  change,
      high24h:    high,
      low24h:     low,
      lastUpdate: DateTime.now(),
      isLive:     true,
    );
  }

  // ─── Chandelles OHLC historiques ─────────────────────────────────────────
  /// Retourne les N dernières chandelles pour le timeframe donné.
  /// Utilisé par AIAnalysisService pour calculer les vrais indicateurs.
  Future<List<Candle>> fetchCandles({
    required String pair,
    required String timeframe,
    int count = 200,
  }) async {
    if (!isConfigured) return _generateSimulatedCandles(pair, count);

    try {
      final interval = _toTwelveInterval(timeframe);
      final symbol   = _formatSymbol(pair);
      final uri = Uri.parse(
        '$_baseUrl/time_series'
        '?symbol=$symbol'
        '&interval=$interval'
        '&outputsize=$count'
        '&apikey=$apiKey',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (data['status'] == 'error' || data.containsKey('code')) {
        throw Exception(data['message'] ?? 'Erreur Twelve Data time_series');
      }

      final values = data['values'] as List<dynamic>;

      // Twelve Data retourne du plus récent au plus ancien → on inverse
      return values.reversed.map((v) {
        final map = v as Map<String, dynamic>;
        return Candle(
          open:      double.parse(map['open'].toString()),
          high:      double.parse(map['high'].toString()),
          low:       double.parse(map['low'].toString()),
          close:     double.parse(map['close'].toString()),
          volume:    double.tryParse(map['volume']?.toString() ?? '0') ?? 0,
          timestamp: DateTime.parse(map['datetime'].toString()),
        );
      }).toList();
    } catch (_) {
      return _generateSimulatedCandles(pair, count);
    }
  }

  // ─── Conversion timeframe app → interval Twelve Data ─────────────────────
  String _toTwelveInterval(String tf) {
    const map = {
      'M5':  '5min',
      'M15': '15min',
      'M30': '30min',
      'H1':  '1h',
      'H4':  '4h',
      'D1':  '1day',
    };
    return map[tf] ?? '1h';
  }

  // ─── Spread typique en pips selon la paire ────────────────────────────────
  double _typicalSpread(String pair) {
    const spreads = {
      'EUR/USD': 1.0,
      'GBP/USD': 1.5,
      'USD/JPY': 1.0,
      'USD/CHF': 1.5,
      'AUD/USD': 1.5,
      'USD/CAD': 1.5,
      'NZD/USD': 2.0,
      'EUR/GBP': 1.5,
      'EUR/JPY': 1.5,
      'GBP/JPY': 2.5,
      'CHF/JPY': 2.5,
      'AUD/JPY': 2.0,
      'EUR/AUD': 2.0,
      'GBP/AUD': 3.0,
    };
    return spreads[pair] ?? 2.0;
  }

  // ─── Chandelles simulées (fallback) ──────────────────────────────────────
  List<Candle> _generateSimulatedCandles(String pair, int count) {
    final baseRates = {
      'EUR/USD': 1.0850, 'GBP/USD': 1.2650, 'USD/JPY': 149.50,
      'USD/CHF': 0.8920, 'AUD/USD': 0.6580, 'USD/CAD': 1.3640,
      'NZD/USD': 0.6050, 'EUR/GBP': 0.8580, 'EUR/JPY': 161.50,
      'GBP/JPY': 189.20, 'CHF/JPY': 167.60, 'AUD/JPY': 98.40,
      'EUR/AUD': 1.6490, 'GBP/AUD': 1.9200,
    };
    double price = baseRates[pair] ?? 1.0;
    final candles = <Candle>[];
    final now = DateTime.now();

    for (int i = count - 1; i >= 0; i--) {
      final variation = price * 0.0008;
      final open  = price;
      final close = price + (variation * (i.isEven ? 0.3 : -0.2));
      final high  = (open > close ? open : close) + variation * 0.5;
      final low   = (open < close ? open : close) - variation * 0.5;
      candles.add(Candle(
        open: open, high: high, low: low, close: close, volume: 1000,
        timestamp: now.subtract(Duration(hours: count - i)),
      ));
      price = close;
    }
    return candles;
  }
}

// ─── Modèle Candle OHLC ──────────────────────────────────────────────────────
class Candle {
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
  final DateTime timestamp;

  const Candle({
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    required this.timestamp,
  });
}
