import 'package:flutter/material.dart';
import '../main.dart';
import '../models/trading_signal.dart';
import '../services/storage_service.dart';
import '../widgets/signal_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _storage = StorageService();
  List<TradingSignal> _signals = [];
  bool _loading = true;
  String _filter = 'TOUS';

  @override
  void initState() {
    super.initState();
    _loadSignals();
  }

  Future<void> _loadSignals() async {
    final signals = await _storage.getSignals();
    setState(() {
      _signals = signals;
      _loading = false;
    });
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: const Text('Effacer l\'historique',
            style: TextStyle(color: AppTheme.textPrim, fontSize: 15)),
        content: const Text('Supprimer tous les signaux enregistrés ?',
            style: TextStyle(color: AppTheme.textSec)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler', style: TextStyle(color: AppTheme.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: AppTheme.bearish)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _storage.clearSignals();
      await _loadSignals();
    }
  }

  List<TradingSignal> get _filtered {
    if (_filter == 'BUY') return _signals.where((s) => s.direction == SignalDirection.buy).toList();
    if (_filter == 'SELL') return _signals.where((s) => s.direction == SignalDirection.sell).toList();
    return _signals;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      appBar: AppBar(
        title: const Text('HISTORIQUE'),
        actions: [
          if (_signals.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _clearHistory,
              color: AppTheme.bearish,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSignals,
        color: AppTheme.accent,
        backgroundColor: AppTheme.bgCard,
        child: Column(
          children: [
            _buildFilterBar(),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: ['TOUS', 'BUY', 'SELL'].map((f) {
          final selected = _filter == f;
          Color col = f == 'BUY' ? AppTheme.bullish : f == 'SELL' ? AppTheme.bearish : AppTheme.accent;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _filter = f),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? col.withOpacity(0.15) : AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: selected ? col : AppTheme.borderColor),
                ),
                alignment: Alignment.center,
                child: Text(f, style: TextStyle(
                  fontSize: 11, color: selected ? col : AppTheme.textMuted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                  letterSpacing: 1,
                )),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.accent));
    }
    if (_filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, color: AppTheme.textMuted, size: 48),
            const SizedBox(height: 12),
            const Text('Aucun signal', style: TextStyle(color: AppTheme.textSec, fontSize: 14)),
            const SizedBox(height: 4),
            const Text('Tes signaux apparaîtront ici',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
      itemCount: _filtered.length,
      itemBuilder: (ctx, i) {
        final s = _filtered[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SignalCard(signal: s, compact: false),
        );
      },
    );
  }
}
