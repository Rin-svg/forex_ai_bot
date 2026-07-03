import 'package:flutter/material.dart';
import '../main.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage          = StorageService();
  final _keyController    = TextEditingController();
  final _tdKeyController  = TextEditingController();
  bool _keyVisible   = false;
  bool _tdKeyVisible = false;
  bool _saved    = false;
  bool _tdSaved  = false;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    final key   = await _storage.getApiKey();
    final tdKey = await _storage.getTwelveDataKey();
    setState(() {
      _keyController.text   = key;
      _tdKeyController.text = tdKey;
    });
  }

  Future<void> _saveKey() async {
    await _storage.saveApiKey(_keyController.text.trim());
    setState(() => _saved = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _saved = false);
  }

  Future<void> _saveTdKey() async {
    await _storage.saveTwelveDataKey(_tdKeyController.text.trim());
    setState(() => _tdSaved = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _tdSaved = false);
  }

  @override
  void dispose() {
    _keyController.dispose();
    _tdKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      appBar: AppBar(title: const Text('PARAMÈTRES')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionLabel('DONNÉES DE MARCHÉ'),
          const SizedBox(height: 8),
          _twelveDataCard(),
          const SizedBox(height: 20),
          _sectionLabel('CONFIGURATION IA'),
          const SizedBox(height: 8),
          _apiKeyCard(),
          const SizedBox(height: 20),
          _sectionLabel('INFORMATIONS'),
          const SizedBox(height: 8),
          _infoCard(),
          const SizedBox(height: 20),
          _sectionLabel('À PROPOS'),
          const SizedBox(height: 8),
          _aboutCard(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) => Text(label,
      style: const TextStyle(fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2));

  // ─── Carte Twelve Data ────────────────────────────────────────────────────
  Widget _twelveDataCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accent.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.show_chart_rounded, color: AppTheme.accent, size: 16),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Twelve Data — Prix en temps réel',
                    style: TextStyle(color: AppTheme.textPrim, fontSize: 13)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.bullish.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.bullish.withOpacity(0.4)),
                ),
                child: const Text('LIVE', style: TextStyle(
                  color: AppTheme.bullish, fontSize: 9, letterSpacing: 1.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Active les prix forex réels et le calcul des indicateurs sur chandelles historiques '
            '(RSI, MACD, EMA, ATR calculés sur vrais OHLC). '
            'Plan gratuit : 8 req/min, 800/jour.',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tdKeyController,
            obscureText: !_tdKeyVisible,
            style: const TextStyle(
                color: AppTheme.textPrim, fontSize: 12, fontFamily: 'SpaceMono'),
            decoration: InputDecoration(
              hintText: 'Colle ta clé Twelve Data ici',
              hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              filled: true,
              fillColor: AppTheme.bgLift,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppTheme.accent.withOpacity(0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.accent),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _tdKeyVisible ? Icons.visibility_off : Icons.visibility,
                  color: AppTheme.textMuted, size: 18,
                ),
                onPressed: () => setState(() => _tdKeyVisible = !_tdKeyVisible),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saveTdKey,
              style: ElevatedButton.styleFrom(
                backgroundColor: _tdSaved ? AppTheme.bullish : AppTheme.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                _tdSaved ? '✓ ENREGISTRÉ' : 'ENREGISTRER LA CLÉ',
                style: const TextStyle(
                  color: AppTheme.bgDeep, fontWeight: FontWeight.w700,
                  fontSize: 12, letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '→ Obtenir une clé gratuite sur twelvedata.com',
            style: TextStyle(color: AppTheme.accent, fontSize: 11,
                decoration: TextDecoration.underline),
          ),
        ],
      ),
    );
  }

  // ─── Carte Anthropic ──────────────────────────────────────────────────────
  Widget _apiKeyCard() {
    return Container(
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
            children: const [
              Icon(Icons.psychology_rounded, color: AppTheme.accent, size: 16),
              SizedBox(width: 8),
              Text('Clé API Anthropic (Claude)',
                  style: TextStyle(color: AppTheme.textPrim, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Requis pour l\'analyse IA réelle. Sans clé, l\'app tourne en mode démo.',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keyController,
            obscureText: !_keyVisible,
            style: const TextStyle(
                color: AppTheme.textPrim, fontSize: 12, fontFamily: 'SpaceMono'),
            decoration: InputDecoration(
              hintText: 'sk-ant-...',
              hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              filled: true,
              fillColor: AppTheme.bgLift,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.accent),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _keyVisible ? Icons.visibility_off : Icons.visibility,
                  color: AppTheme.textMuted, size: 18,
                ),
                onPressed: () => setState(() => _keyVisible = !_keyVisible),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saveKey,
              style: ElevatedButton.styleFrom(
                backgroundColor: _saved ? AppTheme.bullish : AppTheme.bgLift,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: const BorderSide(color: AppTheme.borderColor),
              ),
              child: Text(
                _saved ? '✓ ENREGISTRÉ' : 'ENREGISTRER',
                style: TextStyle(
                  color: _saved ? AppTheme.bgDeep : AppTheme.textPrim,
                  fontWeight: FontWeight.w700,
                  fontSize: 12, letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '→ Obtenir une clé sur console.anthropic.com',
            style: TextStyle(color: AppTheme.accent, fontSize: 11,
                decoration: TextDecoration.underline),
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
    final items = [
      ('Prix forex', 'Twelve Data API (LIVE si clé configurée)'),
      ('Indicateurs', 'RSI, MACD, EMA, Bollinger, ATR sur vrais OHLC'),
      ('Analyse IA', 'Claude Sonnet (mode démo sans clé Anthropic)'),
      ('Historique', 'Jusqu\'à 50 signaux stockés localement'),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('·', style: TextStyle(color: AppTheme.accent, fontSize: 16)),
              const SizedBox(width: 10),
              Expanded(
                child: RichText(
                  text: TextSpan(children: [
                    TextSpan(text: '${item.$1}: ',
                        style: const TextStyle(color: AppTheme.textPrim, fontSize: 12,
                            fontFamily: 'SpaceMono', fontWeight: FontWeight.w700)),
                    TextSpan(text: item.$2,
                        style: const TextStyle(color: AppTheme.textSec, fontSize: 12,
                            fontFamily: 'SpaceMono')),
                  ]),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }

  Widget _aboutCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
                ),
                child: const Icon(Icons.candlestick_chart_rounded,
                    color: AppTheme.accent, size: 20),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ForexAI Bot', style: TextStyle(
                      color: AppTheme.textPrim, fontSize: 14, fontWeight: FontWeight.w700)),
                  Text('v1.1.0 · Claude AI + Twelve Data',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: AppTheme.borderColor),
          const SizedBox(height: 10),
          const Text(
            '⚠️  AVERTISSEMENT\n\nCet outil est à titre éducatif uniquement. '
            'Les signaux générés ne constituent pas des conseils financiers. '
            'Le trading Forex comporte des risques de perte en capital. '
            'Tradez de manière responsable.',
            style: TextStyle(color: AppTheme.warning, fontSize: 11, height: 1.6),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
