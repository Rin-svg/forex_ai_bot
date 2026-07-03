# ForexAI Bot — Flutter Android App

Bot de signaux Forex alimenté par Claude AI (Anthropic).

## Fonctionnalités

- **Analyse IA** : Génère des signaux BUY/SELL avec Entry, TP, SL, R:R
- **14 paires Forex** : Majeures (EUR/USD, GBP/USD...) + Mineures
- **6 timeframes** : M5, M15, M30, H1, H4, D1
- **Indicateurs** : RSI, MACD, EMA 20/50/200, Bollinger Bands, ATR
- **Historique** : Stockage local des 50 derniers signaux
- **Mode démo** : Fonctionne sans clé API

## Prérequis

- Flutter SDK 3.x installé : https://flutter.dev/docs/get-started/install
- Android Studio ou VS Code avec extension Flutter
- JDK 17+

## Installation rapide

```bash
# 1. Ouvre un terminal dans le dossier du projet
cd forex_ai_bot

# 2. Télécharge les dépendances
flutter pub get

# 3. Lance sur un émulateur ou téléphone connecté
flutter run

# 4. Build l'APK release
flutter build apk --release
```

L'APK sera généré dans :
```
build/app/outputs/flutter-apk/app-release.apk
```

## Configuration de la clé API

1. Lance l'app
2. Va dans **Paramètres** (icône engrenage)
3. Entre ta clé API Anthropic (`sk-ant-...`)
4. Appuie sur **Enregistrer**

Obtenir une clé : https://console.anthropic.com

> Sans clé API, l'app fonctionne en **mode démo** avec des signaux simulés.

## Structure du projet

```
lib/
├── main.dart                    # App + thème + navigation
├── models/
│   └── trading_signal.dart      # Modèles de données
├── services/
│   ├── ai_analysis_service.dart # Appels Claude API
│   └── storage_service.dart     # Stockage local
├── screens/
│   ├── home_screen.dart         # Tableau de bord
│   ├── signal_screen.dart       # Génération de signaux
│   ├── history_screen.dart      # Historique
│   └── settings_screen.dart     # Paramètres + clé API
└── widgets/
    ├── signal_card.dart         # Carte signal
    └── market_ticker.dart       # Ticker prix
```

## Intégration d'une vraie API Forex (optionnel)

Remplace `MarketData.simulated()` dans `trading_signal.dart` par un appel
à une vraie API, par exemple :

- **Alpha Vantage** (gratuit) : https://www.alphavantage.co
- **Twelve Data** (gratuit) : https://twelvedata.com
- **Binance API** (crypto + forex) : https://api.binance.com

## Avertissement

> ⚠️ Cet outil est à but éducatif uniquement.
> Les signaux ne constituent pas des conseils financiers.
> Le trading Forex implique des risques de perte en capital.
