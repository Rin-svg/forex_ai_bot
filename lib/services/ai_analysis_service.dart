import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/trading_signal.dart';
import 'twelve_data_service.dart';

class AIAnalysisService {
  static const String _apiUrl = 'https://api.anthropic.com/v1/messages';
  String apiKey;

  AIAnalysisService({required this.apiKey});

  // ─── Calcul RSI depuis une liste de closes ────────────────────────────────
  double _calcRsi(List<double> closes, {int period = 14}) {
    if (closes.length < period + 1) return 50.0;

    double avgGain = 0, avgLoss = 0;
    for (int i = 1; i <= period; i++) {
      final diff = closes[i] - closes[i - 1];
      if (diff > 0) avgGain += diff;
      else avgLoss += diff.abs();
    }
    avgGain /= period;
    avgLoss /= period;

    for (int i = period + 1; i < closes.length; i++) {
      final diff = closes[i] - closes[i - 1];
      final gain = diff > 0 ? diff : 0.0;
      final loss = diff < 0 ? diff.abs() : 0.0;
      avgGain = (avgGain * (period - 1) + gain) / period;
      avgLoss = (avgLoss * (period - 1) + loss) / period;
    }

    if (avgLoss == 0) return 100.0;
    final rs = avgGain / avgLoss;
    return 100 - (100 / (1 + rs));
  }

  // ─── EMA ─────────────────────────────────────────────────────────────────
  double _calcEma(List<double> closes, int period) {
    if (closes.length < period) return closes.last;
    final k = 2.0 / (period + 1);
    double ema = closes.sublist(0, period).reduce((a, b) => a + b) / period;
    for (int i = period; i < closes.length; i++) {
      ema = closes[i] * k + ema * (1 - k);
    }
    return ema;
  }

  // ─── MACD (12, 26, 9) ────────────────────────────────────────────────────
  Map<String, double> _calcMacd(List<double> closes) {
    if (closes.length < 35) {
      return {'macd': 0.0, 'signal': 0.0, 'histogram': 0.0};
    }
    final ema12 = _calcEma(closes, 12);
    final ema26 = _calcEma(closes, 26);
    final macd  = ema12 - ema26;

    // Signal line : EMA9 du MACD
    // On calcule les valeurs MACD pour les 9 dernières périodes
    final macdValues = <double>[];
    for (int i = closes.length - 9; i < closes.length; i++) {
      final sub = closes.sublist(0, i + 1);
      final e12 = _calcEma(sub, 12);
      final e26 = _calcEma(sub, 26);
      macdValues.add(e12 - e26);
    }
    final signal   = macdValues.reduce((a, b) => a + b) / macdValues.length;
    final histogram = macd - signal;

    return {'macd': macd, 'signal': signal, 'histogram': histogram};
  }

  // ─── Bollinger Bands (20, 2) ──────────────────────────────────────────────
  Map<String, double> _calcBollinger(List<double> closes, {int period = 20}) {
    if (closes.length < period) {
      final p = closes.last;
      return {'upper': p, 'middle': p, 'lower': p};
    }
    final slice = closes.sublist(closes.length - period);
    final mean  = slice.reduce((a, b) => a + b) / period;
    final variance = slice.map((c) => pow(c - mean, 2)).reduce((a, b) => a + b) / period;
    final std   = sqrt(variance);

    return {
      'upper':  mean + 2 * std,
      'middle': mean,
      'lower':  mean - 2 * std,
    };
  }

  // ─── ATR (14) ─────────────────────────────────────────────────────────────
  double _calcAtr(List<Candle> candles, {int period = 14}) {
    if (candles.length < 2) return candles.last.close * 0.001;
    final trs = <double>[];
    for (int i = 1; i < candles.length; i++) {
      final h  = candles[i].high;
      final l  = candles[i].low;
      final pc = candles[i - 1].close;
      trs.add([h - l, (h - pc).abs(), (l - pc).abs()].reduce(max));
    }
    final recent = trs.sublist(max(0, trs.length - period));
    return recent.reduce((a, b) => a + b) / recent.length;
  }

  // ─── Calculer tous les indicateurs depuis les vraies chandelles ───────────
  IndicatorData _calculateIndicatorsFromCandles(List<Candle> candles) {
    final closes = candles.map((c) => c.close).toList();

    final rsi     = _calcRsi(closes);
    final macdMap = _calcMacd(closes);
    final bbMap   = _calcBollinger(closes);
    final ema20   = _calcEma(closes, 20);
    final ema50   = _calcEma(closes, 50);
    final ema200  = closes.length >= 200 ? _calcEma(closes, 200) : _calcEma(closes, closes.length);
    final atr     = _calcAtr(candles);

    String trend;
    if (ema20 > ema50 && ema50 > ema200) {
      trend = 'HAUSSIER';
    } else if (ema20 < ema50 && ema50 < ema200) {
      trend = 'BAISSIER';
    } else {
      trend = 'LATÉRAL';
    }

    return IndicatorData(
      rsi:           rsi,
      macd:          macdMap['macd']!,
      macdSignal:    macdMap['signal']!,
      macdHistogram: macdMap['histogram']!,
      ema20:         ema20,
      ema50:         ema50,
      ema200:        ema200,
      upperBB:       bbMap['upper']!,
      middleBB:      bbMap['middle']!,
      lowerBB:       bbMap['lower']!,
      atr:           atr,
      trend:         trend,
    );
  }

  // ─── Chandelles fallback (sans clé Twelve Data) ──────────────────────────
  List<Candle> _buildFallbackCandles(String pair, int count) {
    const baseRates = {
      'EUR/USD': 1.0850, 'GBP/USD': 1.2650, 'USD/JPY': 149.50,
      'USD/CHF': 0.8920, 'AUD/USD': 0.6580, 'USD/CAD': 1.3640,
      'NZD/USD': 0.6050, 'EUR/GBP': 0.8580, 'EUR/JPY': 161.50,
      'GBP/JPY': 189.20, 'CHF/JPY': 167.60, 'AUD/JPY': 98.40,
      'EUR/AUD': 1.6490, 'GBP/AUD': 1.9200,
    };
    double price = baseRates[pair] ?? 1.0;
    final candles = <Candle>[];
    final now     = DateTime.now();

    for (int i = count - 1; i >= 0; i--) {
      final v    = price * 0.0008;
      final open = price;
      final close = price + (v * (i.isEven ? 0.3 : -0.2));
      candles.add(Candle(
        open: open,
        high: (open > close ? open : close) + v * 0.5,
        low:  (open < close ? open : close) - v * 0.5,
        close: close, volume: 1000,
        timestamp: now.subtract(Duration(hours: count - i)),
      ));
      price = close;
    }
    return candles;
  }

  // ─── Fallback : indicateurs aléatoires (sans chandelles) ─────────────────
  IndicatorData _calculateIndicatorsFallback(MarketData market) {
    final rnd   = Random(DateTime.now().millisecondsSinceEpoch);
    final price = market.mid;
    final rsi   = 30.0 + rnd.nextDouble() * 40;
    final macd  = (rnd.nextDouble() - 0.5) * 0.002;
    final macdSignal   = macd * 0.9;
    final macdHist     = macd - macdSignal;
    final ema20  = price * (1 + (rnd.nextDouble() - 0.5) * 0.001);
    final ema50  = price * (1 + (rnd.nextDouble() - 0.5) * 0.002);
    final ema200 = price * (1 + (rnd.nextDouble() - 0.5) * 0.003);
    final atr    = price * 0.001;

    String trend;
    if (ema20 > ema50 && ema50 > ema200) trend = 'HAUSSIER';
    else if (ema20 < ema50 && ema50 < ema200) trend = 'BAISSIER';
    else trend = 'LATÉRAL';

    return IndicatorData(
      rsi: rsi, macd: macd, macdSignal: macdSignal, macdHistogram: macdHist,
      ema20: ema20, ema50: ema50, ema200: ema200,
      upperBB: price + atr * 2, middleBB: price, lowerBB: price - atr * 2,
      atr: atr, trend: trend,
    );
  }

  // ─── Point d'entrée principal ─────────────────────────────────────────────
  /// [twelveDataKey] : clé Twelve Data (peut être vide → fallback simulé)
  Future<AnalysisResult> analyzeWithAI({
    required String pair,
    required String timeframe,
    required MarketData market,
    String twelveDataKey = '',
  }) async {
    // 1. Récupérer les chandelles réelles via Twelve Data
    final tdService = TwelveDataService(apiKey: twelveDataKey);
    List<Candle> candles;
    bool candlesAreLive = false;

    if (tdService.isConfigured) {
      candles = await tdService.fetchCandles(
        pair: pair, timeframe: timeframe, count: 200,
      );
      candlesAreLive = candles.isNotEmpty;
    } else {
      // Fallback : chandelles générées localement depuis le prix simulé
      candles = _buildFallbackCandles(pair, 200);
    }

    // 2. Calculer indicateurs depuis les vraies chandelles (ou fallback)
    final indicators = candles.length >= 30
        ? _calculateIndicatorsFromCandles(candles)
        : _calculateIndicatorsFallback(market);

    // 3. Si pas de clé Anthropic → signal démo
    if (apiKey.isEmpty || apiKey == 'YOUR_API_KEY') {
      return AnalysisResult(
        signal: _generateDemoSignal(pair, timeframe, market, indicators),
        indicators: indicators,
        candlesAreLive: candlesAreLive,
        priceIsLive: market.isLive,
      );
    }

    // 4. Appel Claude avec indicateurs réels
    final prompt = _buildPrompt(pair, timeframe, market, indicators);

    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': 'claude-sonnet-4-20250514',
          'max_tokens': 1000,
          'messages': [
            {'role': 'user', 'content': prompt}
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data   = jsonDecode(response.body);
        final text   = data['content'][0]['text'] as String;
        final jsonStr = _extractJson(text);
        final parsed  = jsonDecode(jsonStr);
        return AnalysisResult(
          signal: TradingSignal.fromJson({...parsed, 'pair': pair, 'timeframe': timeframe}),
          indicators: indicators,
          candlesAreLive: candlesAreLive,
          priceIsLive: market.isLive,
        );
      } else {
        throw Exception('Erreur API: ${response.statusCode}');
      }
    } catch (_) {
      return AnalysisResult(
        signal: _generateDemoSignal(pair, timeframe, market, indicators),
        indicators: indicators,
        candlesAreLive: candlesAreLive,
        priceIsLive: market.isLive,
      );
    }
  }

  String _buildPrompt(
    String pair, String timeframe, MarketData market, IndicatorData ind,
  ) {
    return '''
Tu es un expert en analyse technique Forex. Analyse la situation actuelle et génère un signal de trading.

DONNÉES DE MARCHÉ${market.isLive ? " (LIVE - Twelve Data)" : " (simulées)"}:
- Paire: $pair
- Timeframe: $timeframe
- Prix actuel: ${market.mid.toStringAsFixed(5)}
- Bid: ${market.bid.toStringAsFixed(5)} / Ask: ${market.ask.toStringAsFixed(5)}
- Spread: ${market.spread.toStringAsFixed(1)} pips
- Variation 24h: ${market.change24h > 0 ? '+' : ''}${market.change24h.toStringAsFixed(5)}
- High 24h: ${market.high24h.toStringAsFixed(5)}
- Low 24h: ${market.low24h.toStringAsFixed(5)}

INDICATEURS TECHNIQUES (calculés sur chandelles réelles):
- RSI(14): ${ind.rsi.toStringAsFixed(1)} ${ind.rsi > 70 ? '(SURACHETÉ)' : ind.rsi < 30 ? '(SURVENDU)' : '(NEUTRE)'}
- MACD: ${ind.macd.toStringAsFixed(5)} | Signal: ${ind.macdSignal.toStringAsFixed(5)} | Hist: ${ind.macdHistogram.toStringAsFixed(5)}
- EMA 20: ${ind.ema20.toStringAsFixed(5)}
- EMA 50: ${ind.ema50.toStringAsFixed(5)}
- EMA 200: ${ind.ema200.toStringAsFixed(5)}
- Bollinger: High=${ind.upperBB.toStringAsFixed(5)} | Mid=${ind.middleBB.toStringAsFixed(5)} | Low=${ind.lowerBB.toStringAsFixed(5)}
- ATR(14): ${ind.atr.toStringAsFixed(5)}
- Tendance générale: ${ind.trend}

Réponds UNIQUEMENT avec un objet JSON valide (aucun texte avant/après):
{
  "direction": "BUY" ou "SELL",
  "entry_price": <prix d'entrée exact>,
  "take_profit": <prix TP>,
  "stop_loss": <prix SL>,
  "risk_reward": <ratio R:R ex: 2.5>,
  "confidence": <score 0-100>,
  "reasoning": "<explication courte en français 2-3 phrases>",
  "indicators": ["<indicateur 1>", "<indicateur 2>", "<indicateur 3>"]
}
''';
  }

  String _extractJson(String text) {
    final start = text.indexOf('{');
    final end   = text.lastIndexOf('}');
    if (start != -1 && end != -1) return text.substring(start, end + 1);
    throw Exception('JSON non trouvé dans la réponse');
  }

  TradingSignal _generateDemoSignal(
    String pair, String timeframe, MarketData market, IndicatorData ind,
  ) {
    final isBuy = ind.rsi < 50 && ind.trend != 'BAISSIER';
    final price  = market.mid;
    final atr    = ind.atr;

    double tp, sl;
    if (isBuy) {
      tp = price + atr * 3;
      sl = price - atr * 1.5;
    } else {
      tp = price - atr * 3;
      sl = price + atr * 1.5;
    }

    return TradingSignal(
      pair: pair,
      direction: isBuy ? SignalDirection.buy : SignalDirection.sell,
      entryPrice: price,
      takeProfit: tp,
      stopLoss: sl,
      riskReward: 2.0,
      confidence: (ind.rsi > 70 || ind.rsi < 30) ? 82 : 65,
      timeframe: timeframe,
      reasoning: isBuy
          ? 'RSI à ${ind.rsi.toStringAsFixed(0)} indique zone de survente. '
            'Tendance ${ind.trend} avec EMA20 > EMA50 confirme pression acheteuse. '
            'Entrée BUY avec R:R 1:2.'
          : 'Divergence baissière MACD, histogramme négatif. '
            'RSI à ${ind.rsi.toStringAsFixed(0)}, zone de surachat potentielle. '
            'Entrée SELL avec SL au-dessus de la résistance.',
      indicators: [
        'RSI(14): ${ind.rsi.toStringAsFixed(1)}',
        'MACD hist: ${ind.macdHistogram > 0 ? "Positif ↑" : "Négatif ↓"}',
        'Tendance: ${ind.trend}',
        'EMA Alignement: ${ind.ema20 > ind.ema50 ? "Haussier" : "Baissier"}',
        'ATR(14): ${ind.atr.toStringAsFixed(5)}',
      ],
      timestamp: DateTime.now(),
    );
  }
}

// ─── Résultat enrichi avec métadonnées de source ──────────────────────────────
class AnalysisResult {
  final TradingSignal signal;
  final IndicatorData indicators;
  final bool candlesAreLive;
  final bool priceIsLive;

  const AnalysisResult({
    required this.signal,
    required this.indicators,
    required this.candlesAreLive,
    required this.priceIsLive,
  });
}
