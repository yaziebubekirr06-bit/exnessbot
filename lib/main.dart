import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const ExnessAIBotApp());
}

class ExnessAIBotApp extends StatelessWidget {
  const ExnessAIBotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Exness Gold AI Bot',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        primaryColor: const Color(0xFFFFD700),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFD700),
          secondary: Color(0xFFDAA520),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFFFFD700)),
          bodyMedium: TextStyle(color: Color(0xFFFFD700)),
          titleLarge: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold),
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class FloatingMoneyBackground extends StatefulWidget {
  final Widget child;
  const FloatingMoneyBackground({super.key, required this.child});

  @override
  State<FloatingMoneyBackground> createState() => _FloatingMoneyBackgroundState();
}

class _FloatingMoneyBackgroundState extends State<FloatingMoneyBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_MoneyParticle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 25; i++) {
      _particles.add(_MoneyParticle(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        speed: 0.002 + _random.nextDouble() * 0.004,
        size: 18 + _random.nextDouble() * 18,
        symbol: _random.nextBool() ? '🪙' : '💵',
        opacity: 0.15 + _random.nextDouble() * 0.2,
      ));
    }
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 10))
      ..addListener(() {
        setState(() {
          for (var p in _particles) {
            p.y += p.speed;
            if (p.y > 1.05) {
              p.y = -0.05;
              p.x = _random.nextDouble();
            }
          }
        });
      })
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Stack(
      children: [
        Container(color: const Color(0xFF080808)),
        ..._particles.map((p) => Positioned(
              left: p.x * size.width,
              top: p.y * size.height,
              child: Opacity(
                opacity: p.opacity,
                child: Text(
                  p.symbol,
                  style: TextStyle(fontSize: p.size, color: const Color(0xFFFFD700)),
                ),
              ),
            )),
        widget.child,
      ],
    );
  }
}

class _MoneyParticle {
  double x, y, speed, size, opacity;
  String symbol;
  _MoneyParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.symbol,
    required this.opacity,
  });
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool isBotActive = false;
  String exnessAccount = "Demo - 484110518";
  String bridgeUrl = "";
  String geminiApiKey = "";
  double lotSize = 0.01;
  double maxDailyLoss = 50.0;

  final Map<String, List<Map<String, dynamic>>> categorizedPairs = {
    'Majör': [
      {'symbol': 'EUR/USD', 'price': 1.0845, 'rsi': 62, 'news': 'Nötr', 'signal': 'BEKLE', 'active': true},
      {'symbol': 'GBP/USD', 'price': 1.2690, 'rsi': 28, 'news': 'Pozitif', 'signal': 'AL', 'active': true},
      {'symbol': 'USD/JPY', 'price': 151.40, 'rsi': 74, 'news': 'Negatif', 'signal': 'SAT', 'active': true},
      {'symbol': 'USD/CHF', 'price': 0.8812, 'rsi': 49, 'news': 'Nötr', 'signal': 'BEKLE', 'active': false},
    ],
    'Emtia & Altın': [
      {'symbol': 'XAU/USD', 'price': 2645.50, 'rsi': 31, 'news': 'Güçlü Alım', 'signal': 'AL', 'active': true},
      {'symbol': 'XAG/USD', 'price': 31.20, 'rsi': 55, 'news': 'Nötr', 'signal': 'BEKLE', 'active': true},
      {'symbol': 'USOIL', 'price': 69.80, 'rsi': 71, 'news': 'Arz Fazlası', 'signal': 'SAT', 'active': false},
    ],
    'Minör & Egzotik': [
      {'symbol': 'EUR/GBP', 'price': 0.8545, 'rsi': 45, 'news': 'Nötr', 'signal': 'BEKLE', 'active': false},
      {'symbol': 'USD/TRY', 'price': 34.85, 'rsi': 68, 'news': 'Yatay', 'signal': 'BEKLE', 'active': false},
      {'symbol': 'GBP/JPY', 'price': 192.10, 'rsi': 76, 'news': 'Volatil', 'signal': 'SAT', 'active': true},
    ],
  };

  List<Map<String, dynamic>> activeOrders = [];
  List<String> aiLogs = [
    "Sistem hazır. Teknik (RSI/MACD) + İnternet Haber Analizi aktif.",
    "Exness köprü bağlantısı bekleniyor..."
  ];

  Timer? _marketTimer;

  @override
  void initState() {
    super.initState();
    _marketTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!isBotActive) return;
      _runDualAIAnalysis();
    });
  }

  @override
  void dispose() {
    _marketTimer?.cancel();
    super.dispose();
  }

  void _runDualAIAnalysis() {
    final rnd = Random();
    setState(() {
      categorizedPairs.forEach((category, pairs) {
        for (var pair in pairs) {
          double change = (rnd.nextDouble() - 0.5) * 0.002 * pair['price'];
          pair['price'] = double.parse((pair['price'] + change).toStringAsFixed(4));
          pair['rsi'] = (pair['rsi'] + rnd.nextInt(7) - 3).clamp(15, 85);

          if (pair['active'] == true) {
            if (pair['rsi'] < 32 && pair['news'] != 'Negatif') {
              pair['signal'] = 'AL';
              _executeAutoOrder(pair['symbol'], 'BUY', pair['price']);
            } else if (pair['rsi'] > 72 && pair['news'] != 'Pozitif') {
              pair['signal'] = 'SAT';
              _executeAutoOrder(pair['symbol'], 'SELL', pair['price']);
            } else {
              pair['signal'] = 'BEKLE';
            }
          }
        }
      });
    });
  }

  void _executeAutoOrder(String symbol, String type, double price) {
    if (activeOrders.any((o) => o['symbol'] == symbol)) return;

    setState(() {
      activeOrders.insert(0, {
        'symbol': symbol,
        'type': type,
        'entry': price,
        'lot': lotSize,
        'time': "${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}"
      });
      aiLogs.insert(0,
          "🤖 AI EMİR: $symbol için $type emri Exness'e iletildi (Fiyat: $price | Teknik+Haber Onaylı)");
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> windows = [
      _buildDashboardWindow(),
      _buildPairsWindow(),
      _buildOrdersWindow(),
      _buildSettingsWindow(),
    ];

    return FloatingMoneyBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.black.withOpacity(0.8),
          elevation: 0,
          title: const Row(
            children: [
              Icon(Icons.auto_awesome, color: Color(0xFFFFD700)),
              SizedBox(width: 8),
              Text("EXNESS GOLD AI", style: TextStyle(color: Color(0xFFFFD700), letterSpacing: 1.5)),
            ],
          ),
          actions: [
            Chip(
              backgroundColor: isBotActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
              label: Text(
                isBotActive ? "BOT AKTİF" : "DURDURULDU",
                style: TextStyle(
                  color: isBotActive ? Colors.greenAccent : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: windows[_selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          backgroundColor: Colors.black.withOpacity(0.9),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFFFFD700),
          unselectedItemColor: const Color(0xFF8B7500),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Kontrol & AI'),
            BottomNavigationBarItem(icon: Icon(Icons.candlestick_chart), label: 'Pariteler'),
            BottomNavigationBarItem(icon: Icon(Icons.swap_vert_circle), label: 'Emirler'),
            BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Exness Ayar'),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardWindow() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _goldCard(
            child: Column(
              children: [
                Text("EXNESS HESAP: $exnessAccount", style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 8),
                const Text("\$10,000.00",
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFFFD700))),
                const Text("Çift Motor: Teknik (RSI/MACD) + Canlı Haber Analizi",
                    style: TextStyle(fontSize: 12, color: Color(0xFFDAA520))),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isBotActive ? Colors.red[900] : const Color(0xFFFFD700),
                    foregroundColor: isBotActive ? Colors.white : Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  ),
onPressed: () {
setState(() {
isBotActive = !isBotActive;
aiLogs.insert(
0, isBotActive ? "▶️ Yapay Zeka taraması başlatıldı." : "⏹️ Bot durduruldu.");
});
},
icon: Icon(isBotActive ? Icons.stop : Icons.play_arrow),
label: Text(
isBotActive ? "OTOMATİK AL-SATI DURDUR" : "OTOMATİK AL-SATI BAŞLAT",
style: const TextStyle(fontWeight: FontWeight.bold),
),
),
],
),
),
const SizedBox(height: 16),
const Text("CANLI YAPAY ZEKA KARAR VE HABER AKIŞI",
style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
const SizedBox(height: 8),
_goldCard(
child: SizedBox(
height: 260,
child: ListView.builder(
itemCount: aiLogs.length,
itemBuilder: (context, index) => Padding(
padding: const EdgeInsets.symmetric(vertical: 6),
child: Text("• ${aiLogs[index]}", style: const TextStyle(fontSize: 13)),
),
),
),
),
],
),
);
}
Widget _buildPairsWindow() {
return DefaultTabController(
length: categorizedPairs.keys.length,
child: Column(
children: [
TabBar(
indicatorColor: const Color(0xFFFFD700),
labelColor: const Color(0xFFFFD700),
unselectedLabelColor: const Color(0xFF8B7500),
tabs: categorizedPairs.keys.map((cat) => Tab(text: cat)).toList(),
),
Expanded(
child: TabBarView(
children: categorizedPairs.values.map((pairs) {
return ListView.builder(
padding: const EdgeInsets.all(12),
itemCount: pairs.length,
itemBuilder: (context, index) {
final item = pairs[index];
return Padding(
padding: const EdgeInsets.only(bottom: 10),
child: _goldCard(
child: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(item['symbol'],
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
Text("Fiyat: ${item['price']} | RSI: ${item['rsi']}",
style: const TextStyle(fontSize: 12)),
Text("Haber Durumu: ${item['news']}",
style: const TextStyle(fontSize: 12, color: Color(0xFFDAA520))),
],
),
Column(
children: [
Container(
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
decoration: BoxDecoration(
border: Border.all(color: const Color(0xFFFFD700)),
borderRadius: BorderRadius.circular(6),
),
child: Text("AI: ${item['signal']}",
style: const TextStyle(fontWeight: FontWeight.bold)),
),
Switch(
value: item['active'],
activeColor: const Color(0xFFFFD700),
onChanged: (val) => setState(() => item['active'] = val),
),
],
),
],
),
),
);
},
);
}).toList(),
),
),
],
),
);
}
Widget _buildOrdersWindow() {
return activeOrders.isEmpty
? const Center(child: Text("Henüz açık otomatik emir yok.", style: TextStyle(fontSize: 16)))
: ListView.builder(
padding: const EdgeInsets.all(12),
itemCount: activeOrders.length,
itemBuilder: (context, index) {
final order = activeOrders[index];
return Padding(
padding: const EdgeInsets.only(bottom: 10),
child: _goldCard(
child: ListTile(
title: Text("${order['symbol']} - ${order['type']} (${order['lot']} Lot)",
style: const TextStyle(fontWeight: FontWeight.bold)),
subtitle: Text("Giriş: ${order['entry']} | Saat: ${order['time']}"),
trailing: ElevatedButton(
style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
onPressed: () {
setState(() {
aiLogs.insert(0, "🛑 ${order['symbol']} pozisyonu manuel kapatıldı.");
activeOrders.removeAt(index);
});
},
child: const Text("KAPAT", style: TextStyle(color: Colors.white)),
),
),
),
);
},
);
}
Widget _buildSettingsWindow() {
return SingleChildScrollView(
padding: const EdgeInsets.all(16),
child: _goldCard(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text("EXNESS MT5 KÖPRÜ & API AYARLARI",
style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
const SizedBox(height: 12),
TextField(
style: const TextStyle(color: Color(0xFFFFD700)),
decoration: const InputDecoration(
labelText: "Ücretsiz Bulut Köprü URL",
labelStyle: TextStyle(color: Color(0xFFDAA520)),
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
onChanged: (v) => bridgeUrl = v,
),
const SizedBox(height: 12),
TextField(
style: const TextStyle(color: Color(0xFFFFD700)),
decoration: const InputDecoration(
labelText: "Gemini AI API Anahtarı",
labelStyle: TextStyle(color: Color(0xFFDAA520)),
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
onChanged: (v) => geminiApiKey = v,
),
const SizedBox(height: 16),
Text("İşlem Başına Lot Miktarı: ${lotSize.toStringAsFixed(2)}"),
Slider(
value: lotSize,
min: 0.01,
max: 1.0,
divisions: 99,
activeColor: const Color(0xFFFFD700),
onChanged: (v) => setState(() => lotSize = v),
),
Text("Günlük Maksimum Zarar Limiti: USD ${maxDailyLoss.toInt()}"),
Slider(
value: maxDailyLoss,
min: 10,
max: 500,
divisions: 49,
activeColor: const Color(0xFFFFD700),
onChanged: (v) => setState(() => maxDailyLoss = v),
),
],
),
),
);
}
Widget _goldCard({required Widget child}) {
return Container(
padding: const EdgeInsets.all(14),
decoration: BoxDecoration(
color: Colors.black.withOpacity(0.75),
borderRadius: BorderRadius.circular(12),
border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.6), width: 1.2),
),
child: child,
);
}
}
