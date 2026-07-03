import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/trading_signal.dart';

class StorageService {
  static const String _signalsKey       = 'trading_signals';
  static const String _apiKeyKey        = 'api_key';
  static const String _twelveDataKeyKey = 'twelve_data_key';

  // ─── Clé API Anthropic (Claude) ───────────────────────────────────────────
  Future<String> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey) ?? '';
  }

  Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, key);
  }

  // ─── Clé API Twelve Data ──────────────────────────────────────────────────
  Future<String> getTwelveDataKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_twelveDataKeyKey) ?? '';
  }

  Future<void> saveTwelveDataKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_twelveDataKeyKey, key);
  }

  // ─── Historique des signaux ───────────────────────────────────────────────
  Future<List<TradingSignal>> getSignals() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getStringList(_signalsKey) ?? [];
    return raw.map((s) {
      final json = jsonDecode(s) as Map<String, dynamic>;
      return TradingSignal(
        pair:        json['pair'],
        direction:   json['direction'] == 'BUY'
            ? SignalDirection.buy
            : SignalDirection.sell,
        entryPrice:  (json['entry_price']  as num).toDouble(),
        takeProfit:  (json['take_profit']  as num).toDouble(),
        stopLoss:    (json['stop_loss']    as num).toDouble(),
        riskReward:  (json['risk_reward']  as num).toDouble(),
        confidence:  json['confidence']  as int,
        timeframe:   json['timeframe'],
        reasoning:   json['reasoning'],
        indicators:  List<String>.from(json['indicators'] ?? []),
        timestamp:   DateTime.parse(json['timestamp']),
      );
    }).toList();
  }

  Future<void> saveSignal(TradingSignal signal) async {
    final prefs    = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_signalsKey) ?? [];
    existing.insert(0, jsonEncode(signal.toJson()));
    if (existing.length > 50) existing.removeRange(50, existing.length);
    await prefs.setStringList(_signalsKey, existing);
  }

  Future<void> clearSignals() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_signalsKey);
  }
}
