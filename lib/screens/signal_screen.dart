import 'package:flutter/material.dart';
import '../main.dart';
import '../models/trading_signal.dart';
import '../services/ai_analysis_service.dart';
import '../services/storage_service.dart';
import '../services/twelve_data_service.dart';
import '../widgets/signal_card.dart';
import '../widgets/indicator_grid.dart';

class SignalScreen extends StatefulWidget {
  const SignalScreen({super.key});

  @override
  State<SignalScreen> createState() => _SignalScreenState();
}

class _SignalScreenState extends State<SignalScreen> {
  String _selectedPair      = 'EUR/USD';
  String _selectedTimeframe = 'H1';
  bool _isAnalyzing         = false;
  TradingSignal?   _currentSignal;
  MarketData?      _currentMarket;
  IndicatorData?   _indicators;
  String _statusMessage     = 'Prêt à analyser';
  bool _priceIsLive         = false;
  bool _candlesAreLive      = false;

  final _storage = StorageService();

  @override
  void initState() {
    super.initState();
    _refreshMarket();
  }

  Future<void> _refreshMarket() async {
    setState(() => _currentMarket = MarketData.simulated(_selectedPair));

    final tdKey = await _storage.getTwelveDataKey();
    if (tdKey.isNotEmpty) {
      final service = TwelveDataService(apiKey: tdKey);
      final data    = await service.fetchQuote(_selectedPair);
      if (mounted) {
        setState(() {
          _currentMarket = data;
          _priceIsLive   = data.isLive;
        });
      }
    }
  }

  Future<void> _analyze() async {
    setState(() {
      _isAnalyzing   = true;
      _statusMessage = 'Récupération du prix en temps réel...';
      _currentSignal = null;
    });

    final anthropicKey = await _storage.getApiKey();
    final tdKey        = await _storage.getTwelveDataKey();

    // 1. Prix live
    if (tdKey.isNotEmpty) {
      final tdService = TwelveDataService(apiKey: tdKey);
      final liveData  = await tdService.fetchQuote(_selectedPair);
      if (mounted) setState(() => _currentMarket = liveData);
    } else {
      if (mounted) setState(() => _currentMarket = MarketData.simulated(_selectedPair));
    }

    if (!mounted) return;
    setState(() => _statusMessage = 'Récupération des chandelles OHLC...');

    final service = AIAnalysisService(apiKey: anthropicKey);

    if (!mounted) return;
    setState(() => _statusMessage = 'Calcul des indicateurs techniques...');

    try {
      final result = await service.analyzeWithAI(
        pair:          _selectedPair,
        timeframe:     _selectedTimeframe,
        market:        _currentMarket!,
        twelveDataKey: tdKey,
      );

      if (!mounted) return;
      setState(() => _statusMessage = 'Analyse IA Claude en cours...');

      await _storage.saveSignal(result.signal);

      if (!mounted) return;
      setState(() {
        _currentSignal  = result.signal;
        _indicators     = result.indicators;
        _priceIsLive    = result.priceIsLive;
        _candlesAreLive = result.candlesAreLive;
        _isAnalyzing    = false;
        _statusMessage  = 'Analyse terminée';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing   = false;
        _statusMessage = 'Erreur: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      appBar: AppBar(
        title: const Text('ANALYSE IA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshMarket,
            tooltip: 'Actualiser prix',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPairSelector(),
            const SizedBox(height: 16),
            _buildTimeframeSelector(),
            const SizedBox(height: 16),
            if (_currentMarket != null) _buildPriceDisplay(),
            const SizedBox(height: 20),
            _buildAnalyzeButton(),
            const SizedBox(height: 20),
            if (_isAnalyzing) _buildAnalyzingState(),
            if (_currentSignal != null && !_isAnalyzing) ...[
              // Badge source de données
              _buildDataSourceBadge(),
              const SizedBox(height: 12),
              const Text('SIGNAL GÉNÉRÉ',
                  style: TextStyle(
                      fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2)),
              const SizedBox(height: 8),
              SignalCard(signal: _currentSignal!),
              const SizedBox(height: 16),
              _buildDetailedBreakdown(),
            ],
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  // ─── Badge "LIVE" / "SIMULÉ" ──────────────────────────────────────────────
  Widget _buildDataSourceBadge() {
    final bothLive = _priceIsLive && _candlesAreLive;
    final anyLive  = _priceIsLive || _candlesAreLive;
    final color    = bothLive ? AppTheme.bullish : anyLive ? AppTheme.warning : AppTheme.textMuted;
    final label    = bothLive
        ? '● DONNÉES LIVE — Twelve Data'
        : anyLive
            ? '◐ DONNÉES PARTIELLES — Twelve Data'
            : '○ MODE SIMULÉ — configurer Twelve Data';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 10, letterSpacing: 1)),
    );
  }

  Widget _buildPairSelector() {
    final allPairs = [...ForexPairs.majors, ...ForexPairs.minors];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PAIRE FOREX',
            style: TextStyle(
                fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: allPairs.map((p) {
            final selected = _selectedPair == p;
            return GestureDetector(
              onTap: () {
                setState(() => _selectedPair = p);
                _refreshMarket();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: selected ? AppTheme.accent : AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected ? AppTheme.accent : AppTheme.borderColor,
                  ),
                ),
                child: Text(p,
                    style: TextStyle(
                      fontSize: 11,
                      color: selected ? AppTheme.bgDeep : AppTheme.textSec,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.normal,
                    )),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTimeframeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('TIMEFRAME',
            style: TextStyle(
                fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2)),
        const SizedBox(height: 8),
        Row(
          children: ForexPairs.timeframes.map((tf) {
            final selected = _selectedTimeframe == tf;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTimeframe = tf),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.accent : AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? AppTheme.accent : AppTheme.borderColor,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(tf,
                      style: TextStyle(
                        fontSize: 11,
                        color: selected ? AppTheme.bgDeep : AppTheme.textSec,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.normal,
                      )),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPriceDisplay() {
    final m    = _currentMarket!;
    final isUp = m.change24h >= 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: m.isLive
              ? AppTheme.accent.withOpacity(0.4)
              : AppTheme.borderColor,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(_selectedPair,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                          letterSpacing: 1)),
                  const SizedBox(width: 8),
                  if (m.isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.bullish.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                            color: AppTheme.bullish.withOpacity(0.4)),
                      ),
                      child: const Text('LIVE',
                          style: TextStyle(
                              color: AppTheme.bullish,
                              fontSize: 8,
                              letterSpacing: 1)),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.textMuted.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                            color: AppTheme.textMuted.withOpacity(0.4)),
                      ),
                      child: const Text('SIM',
                          style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 8,
                              letterSpacing: 1)),
                    ),
                ],
              ),
              Text(
                m.mid.toStringAsFixed(_selectedPair.contains('JPY') ? 3 : 5),
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrim),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(
                    isUp ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                    color: isUp ? AppTheme.bullish : AppTheme.bearish,
                  ),
                  Text(
                    '${(m.change24h / m.mid * 100).abs().toStringAsFixed(3)}%',
                    style: TextStyle(
                      color: isUp ? AppTheme.bullish : AppTheme.bearish,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text('Spread: ${m.spread.toStringAsFixed(1)} pips',
                  style: const TextStyle(
                      fontSize: 10, color: AppTheme.textMuted)),
              Text(
                'H: ${m.high24h.toStringAsFixed(_selectedPair.contains('JPY') ? 3 : 5)}  '
                'L: ${m.low24h.toStringAsFixed(_selectedPair.contains('JPY') ? 3 : 5)}',
                style: const TextStyle(fontSize: 9, color: AppTheme.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzeButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isAnalyzing ? null : _analyze,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accent,
          disabledBackgroundColor: AppTheme.bgLift,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
        child: _isAnalyzing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.bgDeep,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome, color: AppTheme.bgDeep, size: 18),
                  SizedBox(width: 8),
                  Text('ANALYSER AVEC L\'IA',
                      style: TextStyle(
                        color: AppTheme.bgDeep,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        fontSize: 13,
                      )),
                ],
              ),
      ),
    );
  }

  Widget _buildAnalyzingState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
                color: AppTheme.accent, strokeWidth: 2),
          ),
          const SizedBox(height: 16),
          Text(_statusMessage,
              style: const TextStyle(color: AppTheme.textSec, fontSize: 13),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(_selectedPair,
              style: const TextStyle(
                  color: AppTheme.accent, fontSize: 11, letterSpacing: 2)),
        ],
      ),
    );
  }

  Widget _buildDetailedBreakdown() {
    final s = _currentSignal!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('ANALYSE DÉTAILLÉE',
            style: TextStyle(
                fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Raisonnement IA',
                      style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textMuted,
                          letterSpacing: 1)),
                  const Spacer(),
                  if (_candlesAreLive)
                    const Text('sur données réelles',
                        style: TextStyle(
                            fontSize: 9, color: AppTheme.bullish)),
                ],
              ),
              const SizedBox(height: 8),
              Text(s.reasoning,
                  style: const TextStyle(
                      fontSize: 13, color: AppTheme.textSec, height: 1.6)),
              const SizedBox(height: 16),
              const Divider(color: AppTheme.borderColor),
              const SizedBox(height: 12),
              const Text('Indicateurs calculés',
                  style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                      letterSpacing: 1)),
              const SizedBox(height: 8),
              ...s.indicators.map((ind) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppTheme.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(ind,
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSec)),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }
}
