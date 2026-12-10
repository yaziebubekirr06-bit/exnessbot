import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const GoldAIBotApp());
}

class GoldAIBotApp extends StatelessWidget {
  const GoldAIBotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gold AI Forex Bot',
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

  String brokerMode = 'SANAL';
  String geminiApiKey = "";
  String oandaAccountId = "";
  String oandaToken = "";
  bool isOandaLive = false;
  String exnessBridgeUrl = "";
  String exnessAccountNo = "";

  double balance = 10000.00;
  String currency = "USD";
  double lotSize = 0.05;

  final Map<String, List<Map<String, dynamic>>> categorizedPairs = {
    'Majör': [
      {'yahoo': 'EURUSD=X', 'oanda': 'EUR_USD', 'mt5': 'EURUSD', 'label': 'EUR/USD', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': true},
      {'yahoo': 'GBPUSD=X', 'oanda': 'GBP_USD', 'mt5': 'GBPUSD', 'label': 'GBP/USD', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': true},
      {'yahoo': 'JPY=X', 'oanda': 'USD_JPY', 'mt5': 'USDJPY', 'label': 'USD/JPY', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': true},
      {'yahoo': 'CHF=X', 'oanda': 'USD_CHF', 'mt5': 'USDCHF', 'label': 'USD/CHF', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': false},
    ],
    'Emtia & Altın': [
      {'yahoo': 'GC=F', 'oanda': 'XAU_USD', 'mt5': 'XAUUSD', 'label': 'XAU/USD (Altın)', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': true},
      {'yahoo': 'SI=F', 'oanda': 'XAG_USD', 'mt5': 'XAGUSD', 'label': 'XAG/USD (Gümüş)', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': false},
      {'yahoo': 'CL=F', 'oanda': 'WTICO_USD', 'mt5': 'USOIL', 'label': 'USOIL (Petrol)', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': false},
    ],
    'Minör & Egzotik': [
      {'yahoo': 'EURGBP=X', 'oanda': 'EUR_GBP', 'mt5': 'EURGBP', 'label': 'EUR/GBP', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': false},
      {'yahoo': 'TRY=X', 'oanda': 'USD_TRY', 'mt5': 'USDTRY', 'label': 'USD/TRY', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': true},
      {'yahoo': 'GBPJPY=X', 'oanda': 'GBP_JPY', 'mt5': 'GBPJPY', 'label': 'GBP/JPY', 'price': 0.0, 'prevPrice': 0.0, 'aiReason': 'Hazır', 'signal': 'BEKLE', 'active': true},
    ],
  };

  List<Map<String, dynamic>> openTrades = [];
  List<String> aiLogs = [
    "Sistem hazır. Ayarlardan Gemini API Key girip hemen başlatabilir veya Broker bağlayabilirsiniz."
  ];

  Timer? _marketTimer;

  @override
  void initState() {
    super.initState();
    _fetchAllLivePrices();
    _marketTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      _fetchAllLivePrices();
      if (isBotActive) {
        _runAIAnalysisCycle();
      }
    });
  }

  @override
  void dispose() {
    _marketTimer?.cancel();
    super.dispose();
  }

  void _addLog(String msg) {
    setState(() {
      String time = "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
      aiLogs.insert(0, "[$time] $msg");
    });
  }

  String get _oandaHost => isOandaLive ? 'https://oanda.com' : 'https://oanda.com';

  Future<void> _syncBrokerAccount() async {
    if (brokerMode == 'OANDA' && oandaAccountId.isNotEmpty && oandaToken.isNotEmpty) {
      try {
        final uri = Uri.https(_oandaHost, '/v3/accounts/$oandaAccountId/summary');
        final res = await http.get(uri, headers: {'Authorization': 'Bearer $oandaToken'});
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          setState(() {
            balance = double.tryParse(data['account']['balance'].toString()) ?? balance;
            currency = data['account']['currency'] ?? 'USD';
          });
          _addLog("✅ OANDA hesabı senkronize edildi ($balance $currency).");
        } else {
          _addLog("⚠️ OANDA bağlantı hatası: ID veya Token kontrol edin.");
        }
      } catch (e) {
        _addLog("⚠️ OANDA sunucusuna ulaşılamadı.");
      }
    } else if (brokerMode == 'EXNESS_BRIDGE' && exnessBridgeUrl.isNotEmpty) {
      try {
        final res = await http.get(Uri.parse('$exnessBridgeUrl/status'));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          setState(() {
            balance = (data['balance'] as num?)?.toDouble() ?? balance;
          });
          _addLog("✅ Exness MT5 Köprüsü bağlandı ($balance USD).");
        }
      } catch (e) {
        _addLog("⚠️ Exness köprü sunucusu yanıt vermiyor.");
      }
    }
  }

  Future<void> _fetchAllLivePrices() async {
    for (var category in categorizedPairs.values) {
      for (var item in category) {
        try {
          final symbol = item['yahoo'];
          final uri = Uri.https('https://yahoo.com', '/v8/finance/chart/$symbol', {'interval': '1m', 'range': '1d'});
          final res = await http.get(uri);
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            final meta = data['chart']['result'][0]['meta'];
            double livePrice = (meta['regularMarketPrice'] as num).toDouble();
            double prevClose = (meta['chartPreviousClose'] as num).toDouble();

            setState(() {
              item['price'] = livePrice;
              item['prevPrice'] = prevClose;
            });

            for (var trade in openTrades) {
              if (trade['label'] == item['label']) {
                double diff = livePrice - trade['entry'];
                if (trade['type'] == 'SAT') diff = -diff;
                double multiplier = item['label'].contains('JPY') || item['label'].contains('TRY') ? 100 : 10000;
                if (item['label'].contains('Altın') || item['label'].contains('Petrol')) multiplier = 100;
                trade['pnl'] = diff * multiplier * trade['lot'];
              }
            }
          }
        } catch (_) {}
      }
    }
  }

  Future<void> _runAIAnalysisCycle() async {
    if (geminiApiKey.isEmpty) {
      _addLog("⚠️ Lütfen Broker & AI sekmesinden Gemini API Anahtarınızı girin!");
      setState(() => isBotActive = false);
      return;
    }

    for (var category in categorizedPairs.values) {
      for (var item in category) {
        if (item['active'] == true && item['price'] > 0) {
          await _analyzeSinglePairWithGemini(item);
        }
      }
    }
  }

  Future<void> _analyzeSinglePairWithGemini(Map<String, dynamic> item) async {
    try {
      String label = item['label'];
      double price = item['price'];
      double prev = item['prevPrice'];
double changePct = prev > 0 ? ((price - prev) / prev) * 100 : 0.0;
final prompt =
"Sen profesyonel bir Forex yapay zeka uzmanısın. Parite: $label, Canlı Fiyat: $price, Günlük Değişim: %${changePct.toStringAsFixed(2)}. "
"Hem güncel küresel ekonomik haberleri hem de teknik fiyat hareketini analiz et. "
"Sadece şu JSON formatında cevap ver: {"karar": "AL" veya "SAT" veya "BEKLE", "neden": "maksimum 4 kelimelik Türkçe sebep"}";
final uri = Uri.https('googleapis.com', '/v1beta/models/gemini-2.5-flash:generateContent', {'key': geminiApiKey});
final res = await http.post(
uri,
headers: {'Content-Type': 'application/json'},
body: jsonEncode({
"contents": [
{
"parts": [
{"text": prompt}
]
}
]
}),
);
if (res.statusCode == 200) {
final body = jsonDecode(res.body);
String text = body['candidates'][0]['content']['parts'][0]['text'];
text = text.replaceAll('json', '').replaceAll('', '').trim();
final parsed = jsonDecode(text);
String karar = parsed['karar'] ?? 'BEKLE';
String neden = parsed['neden'] ?? 'Piyasa izleniyor';
setState(() {
item['signal'] = karar;
item['aiReason'] = neden;
});
_addLog("🤖 $label ($price) -> $karar | $neden");
if ((karar == 'AL' || karar == 'SAT') && !openTrades.any((t) => t['label'] == label)) {
await _dispatchOrderToSelectedBroker(item, karar);
}
}
} catch (e) {
_addLog("⚠️ ${item['label']} AI analiz yanıtı bekleniyor...");
}
}
Future _dispatchOrderToSelectedBroker(Map<String, dynamic> item, String karar) async {
String label = item['label'];
double price = item['price'];
String orderId = DateTime.now().millisecondsSinceEpoch.toString();
if (brokerMode == 'OANDA' && oandaAccountId.isNotEmpty && oandaToken.isNotEmpty) {
int units = (lotSize * 100000).toInt();
if (karar == 'SAT') units = -units;
try {
final uri = Uri.https(_oandaHost, '/v3/accounts/$oandaAccountId/orders');
final res = await http.post(
uri,
headers: {
'Authorization': 'Bearer $oandaToken',
'Content-Type': 'application/json',
},
body: jsonEncode({
"order": {
"units": units.toString(),
"instrument": item['oanda'],
"timeInForce": "FOK",
"type": "MARKET",
"positionFill": "DEFAULT"
}
}),
);
if (res.statusCode == 201) {
final data = jsonDecode(res.body);
orderId = data['orderFillTransaction']?['id']?.toString() ?? orderId;
_addLog("🚀 OANDA GERÇEK EMİR İLETİLDİ: $label $karar ($lotSize Lot)");
} else {
_addLog("❌ OANDA Emir Reddedildi (${res.statusCode})");
return;
}
} catch (e) {
_addLog("❌ OANDA Emir Bağlantı Hatası");
return;
}
} else if (brokerMode == 'EXNESS_BRIDGE' && exnessBridgeUrl.isNotEmpty) {
try {
final res = await http.post(
Uri.parse('$exnessBridgeUrl/trade'),
headers: {'Content-Type': 'application/json'},
body: jsonEncode({
'symbol': item['mt5'],
'action': karar == 'AL' ? 'BUY' : 'SELL',
'volume': lotSize,
}),
);
if (res.statusCode == 200) {
_addLog("🚀 EXNESS MT5 EMİR İLETİLDİ: $label $karar ($lotSize Lot)");
} else {
_addLog("❌ Exness Köprü Hatası");
return;
}
} catch (e) {
_addLog("❌ Exness Sunucu Bağlantı Hatası");
return;
}
} else {
_addLog("✅ SANAL KASA EMİR AÇILDI: $label $karar ($lotSize Lot @ $price)");
}
setState(() {
openTrades.insert(0, {
'id': orderId,
'label': label,
'type': karar,
'entry': price,
'lot': lotSize,
'pnl': 0.0,
'broker': brokerMode,
'time': "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}"
});
});
}
@override
Widget build(BuildContext context) {
double totalFloatingPnL = openTrades.fold(0.0, (sum, t) => sum + (t['pnl'] as double));
final List windows = [
_buildDashboardWindow(totalFloatingPnL),
_buildPairsWindow(),
_buildOrdersWindow(),
_buildSettingsWindow(),
];
return FloatingMoneyBackground(
child: Scaffold(
backgroundColor: Colors.transparent,
appBar: AppBar(
backgroundColor: Colors.black.withOpacity(0.85),
elevation: 0,
title: const Row(
children: [
Icon(Icons.auto_awesome, color: Color(0xFFFFD700)),
SizedBox(width: 8),
Text("GOLD AI FOREX", style: TextStyle(color: Color(0xFFFFD700), letterSpacing: 1.5)),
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
BottomNavigationBarItem(icon: Icon(Icons.candlestick_chart), label: 'Canlı Kurlar'),
BottomNavigationBarItem(icon: Icon(Icons.swap_vert_circle), label: 'Pozisyonlar'),
BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Broker & AI'),
],
),
),
);
}
Widget _buildDashboardWindow(double floatingPnL) {
String modeLabel = brokerMode == 'OANDA'
? "OANDA (${isOandaLive ? 'GERÇEK' : 'DEMO'})"
: brokerMode == 'EXNESS_BRIDGE'
? "EXNESS MT5 KÖPRÜSÜ"
: "DAHİLİ CANLI SANAL KASA";
return SingleChildScrollView(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
_goldCard(
child: Column(
children: [
Text("MOD: $modeLabel",
style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDAA520))),
const SizedBox(height: 6),
Text("$currency ${(balance + floatingPnL).toStringAsFixed(2)}",
style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFFFFD700))),
Text(
"Anlık Açık K/Z: ${floatingPnL >= 0 ? '+' : ''}${floatingPnL.toStringAsFixed(2)} $currency",
style: TextStyle(
fontSize: 13,
fontWeight: FontWeight.bold,
color: floatingPnL >= 0 ? Colors.greenAccent : Colors.redAccent),
),
const SizedBox(height: 16),
ElevatedButton.icon(
style: ElevatedButton.styleFrom(
backgroundColor: isBotActive ? Colors.red[900] : const Color(0xFFFFD700),
foregroundColor: isBotActive ? Colors.white : Colors.black,
padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
),
onPressed: () {
setState(() => isBotActive = !isBotActive);
if (isBotActive) {
_addLog("▶️ Canlı piyasa ve Gemini AI taraması başlatıldı ($modeLabel)...");
_runAIAnalysisCycle();
} else {
_addLog("⏹️ Otomatik al-sat durduruldu.");
}
},
icon: Icon(isBotActive ? Icons.stop : Icons.play_arrow),
label: Text(
isBotActive ? "OTOMATİK AL-SATI DURDUR" : "CANLI AL-SATI BAŞLAT",
style: const TextStyle(fontWeight: FontWeight.bold),
),
),
],
),
),
const SizedBox(height: 16),
const Text("CANLI YAPAY ZEKA VE EMİR AKIŞI",
style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
const SizedBox(height: 8),
_goldCard(
child: SizedBox(
height: 260,
child: ListView.builder(
itemCount: aiLogs.length,
itemBuilder: (context, index) => Padding(
padding: const EdgeInsets.symmetric(vertical: 6),
child: Text(aiLogs[index], style: const TextStyle(fontSize: 13)),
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
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(item['label'],
style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
Text("Canlı Kur: ${item['price'] == 0.0 ? 'Yükleniyor...' : item['price']}",
style: const TextStyle(fontSize: 13)),
Text("AI Analiz: ${item['aiReason']}",
style: const TextStyle(fontSize: 12, color: Color(0xFFDAA520))),
],
),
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
return openTrades.isEmpty
? const Center(child: Text("Henüz açık pozisyon yok.", style: TextStyle(fontSize: 16)))
: ListView.builder(
padding: const EdgeInsets.all(12),
itemCount: openTrades.length,
itemBuilder: (context, index) {
final trade = openTrades[index];
double pnl = trade['pnl'];
return Padding(
padding: const EdgeInsets.only(bottom: 10),
child: _goldCard(
child: ListTile(
title: Text("${trade['label']} - ${trade['type']} (${trade['lot']} Lot)",
style: const TextStyle(fontWeight: FontWeight.bold)),
subtitle: Text(
"Giriş: ${trade['entry']} | K/Z: ${pnl >= 0 ? '+' : ''}${pnl.toStringAsFixed(2)} $currency",
style: TextStyle(color: pnl >= 0 ? Colors.greenAccent : Colors.redAccent),
),
trailing: ElevatedButton(
style: ElevatedButton.styleFrom(backgroundColor: Colors.red[900]),
onPressed: () async {
if (trade['broker'] == 'OANDA' && oandaToken.isNotEmpty) {
try {
final uri = Uri.https(oandaHost, '/v3/accounts/$oandaAccountId/trades/${trade['id']}/close');
await http.put(uri, headers: {'Authorization': 'Bearer $oandaToken', 'Content-Type': 'application/json'});
} catch () {}
}
setState(() {
balance += pnl;
_addLog("🛑 ${trade['label']} kapatıldı (Net: ${pnl.toStringAsFixed(2)} $currency)");
openTrades.removeAt(index);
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
const Text("1. YAPAY ZEKA (ZORUNLU)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
const SizedBox(height: 10),
TextField(
style: const TextStyle(color: Color(0xFFFFD700)),
decoration: const InputDecoration(
labelText: "Gemini AI API Anahtarı",
labelStyle: TextStyle(color: Color(0xFFDAA520)),
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
onChanged: (v) => geminiApiKey = v.trim(),
),
const SizedBox(height: 18),
const Text("2. HESAP VE BROKER SEÇİMİ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
const SizedBox(height: 8),
DropdownButtonFormField(
value: brokerMode,
dropdownColor: Colors.black,
style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold),
decoration: const InputDecoration(
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
items: const [
DropdownMenuItem(value: 'SANAL', child: Text("Dahili Canlı Sanal Kasa (Kayıtsız)")),
DropdownMenuItem(value: 'OANDA', child: Text("OANDA Hesabıma Bağla (Demo/Gerçek)")),
DropdownMenuItem(value: 'EXNESS_BRIDGE', child: Text("Exness / MT5 Hesabıma Bağla")),
],
onChanged: (val) => setState(() => brokerMode = val ?? 'SANAL'),
),
const SizedBox(height: 12),
if (brokerMode == 'OANDA') ...[
TextField(
style: const TextStyle(color: Color(0xFFFFD700)),
decoration: const InputDecoration(
labelText: "OANDA Account ID (Örn: 101-004-...)",
labelStyle: TextStyle(color: Color(0xFFDAA520)),
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
onChanged: (v) => oandaAccountId = v.trim(),
),
const SizedBox(height: 10),
TextField(
style: const TextStyle(color: Color(0xFFFFD700)),
decoration: const InputDecoration(
labelText: "OANDA API Token",
labelStyle: TextStyle(color: Color(0xFFDAA520)),
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
onChanged: (v) => oandaToken = v.trim(),
),
SwitchListTile(
title: const Text("Gerçek Hesap (Live) Modu", style: TextStyle(fontSize: 14)),
subtitle: const Text("Kapalı = Demo (Practice), Açık = Gerçek Para", style: TextStyle(fontSize: 11)),
value: isOandaLive,
activeColor: Colors.redAccent,
onChanged: (v) => setState(() => isOandaLive = v),
),
],
if (brokerMode == 'EXNESS_BRIDGE') ...[
TextField(
style: const TextStyle(color: Color(0xFFFFD700)),
decoration: const InputDecoration(
labelText: "Exness MT5 Köprü URL (Render/VPS)",
labelStyle: TextStyle(color: Color(0xFFDAA520)),
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
onChanged: (v) => exnessBridgeUrl = v.trim(),
),
const SizedBox(height: 10),
TextField(
style: const TextStyle(color: Color(0xFFFFD700)),
decoration: const InputDecoration(
labelText: "Exness Hesap No (Bilgi Amaçlı)",
labelStyle: TextStyle(color: Color(0xFFDAA520)),
enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFFFD700))),
),
onChanged: (v) => exnessAccountNo = v.trim(),
),
],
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
const SizedBox(height: 10),
Row(
children: [
Expanded(
child: ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: const Color(0xFFFFD700),
foregroundColor: Colors.black,
),
onPressed: () {
_fetchAllLivePrices();
_syncBrokerAccount();
},
child: const Text("BAĞLANTI & KUR YENİLE", style: TextStyle(fontWeight: FontWeight.bold)),
),
),
],
)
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
