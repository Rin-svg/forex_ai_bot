import 'package:flutter/material.dart';
import '../main.dart';
import '../models/trading_signal.dart';
import '../services/storage_service.dart';
import '../widgets/market_ticker.dart';
import '../widgets/signal_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  List<TradingSignal> _recentSignals = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final signals = await _storage.getSignals();
    setState(() {
      _recentSignals = signals.take(3).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.accent,
        backgroundColor: AppTheme.bgCard,
        child: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(child: _buildHeader()),
            SliverToBoxAdapter(child: _buildTickerRow()),
            SliverToBoxAdapter(child: _buildMarketOverview()),
            SliverToBoxAdapter(child: _buildRecentSignals()),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 0,
      backgroundColor: AppTheme.bgDeep,
      title: Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(
              color: AppTheme.bullish,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppTheme.bullish.withOpacity(0.5), blurRadius: 6)],
            ),
          ),
          const SizedBox(width: 8),
          const Text('FOREXAI', style: TextStyle(
            letterSpacing: 3,
            fontSize: 15,
            color: AppTheme.textPrim,
          )),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.accent.withOpacity(0.4)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text('LIVE', style: TextStyle(
              fontSize: 9, color: AppTheme.accent, letterSpacing: 2,
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tableau de bord',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.textPrim),
          ),
          const SizedBox(height: 4),
          Text(
            _formatDate(),
            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, letterSpacing: 1),
          ),
          const SizedBox(height: 16),
          _buildStatRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildStatRow() {
    return Row(
      children: [
        _statBox('SIGNAUX', '${_recentSignals.length}', AppTheme.accent),
        const SizedBox(width: 10),
        _statBox('BUY', '${_recentSignals.where((s) => s.direction == SignalDirection.buy).length}', AppTheme.bullish),
        const SizedBox(width: 10),
        _statBox('SELL', '${_recentSignals.where((s) => s.direction == SignalDirection.sell).length}', AppTheme.bearish),
      ],
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9, color: color, letterSpacing: 1.5)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildTickerRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text('PAIRES MAJEURES',
            style: TextStyle(fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2)),
        ),
        SizedBox(
          height: 72,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: ForexPairs.majors.length,
            itemBuilder: (ctx, i) => MarketTickerCard(pair: ForexPairs.majors[i]),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildMarketOverview() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('APERÇU MARCHÉ',
            style: TextStyle(fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2)),
          const SizedBox(height: 8),
          _marketSentimentCard(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _marketSentimentCard() {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Sentiment Marché', style: TextStyle(color: AppTheme.textSec, fontSize: 12)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.bullish.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.bullish.withOpacity(0.3)),
                ),
                child: const Text('HAUSSIER', style: TextStyle(
                  color: AppTheme.bullish, fontSize: 9, letterSpacing: 1.5)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: 0.65,
              backgroundColor: AppTheme.bearish.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.bullish),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SELL 35%', style: TextStyle(fontSize: 9, color: AppTheme.bearish)),
              Text('BUY 65%', style: TextStyle(fontSize: 9, color: AppTheme.bullish)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSignals() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SIGNAUX RÉCENTS',
            style: TextStyle(fontSize: 9, color: AppTheme.textMuted, letterSpacing: 2)),
          const SizedBox(height: 8),
          if (_loading)
            const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          else if (_recentSignals.isEmpty)
            _emptyState()
          else
            ...(_recentSignals.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SignalCard(signal: s, compact: true),
            ))),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Icon(Icons.analytics_outlined, color: AppTheme.textMuted, size: 40),
          const SizedBox(height: 12),
          const Text('Aucun signal encore',
            style: TextStyle(color: AppTheme.textSec, fontSize: 13)),
          const SizedBox(height: 4),
          const Text('Appuie sur "Analyse" pour générer\nton premier signal IA',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ],
      ),
    );
  }

  String _formatDate() {
    final now = DateTime.now();
    const months = ['Jan','Fév','Mar','Avr','Mai','Jun','Jul','Aoû','Sep','Oct','Nov','Déc'];
    return '${now.day} ${months[now.month - 1]} ${now.year} · ${now.hour.toString().padLeft(2,'0')}:${now.minute.toString().padLeft(2,'0')} GMT';
  }
}
