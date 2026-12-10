import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const BekoTradersBotApp());

class BekoTradersBotApp extends StatelessWidget {
  const BekoTradersBotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080A0F),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/images/app_logo.png',
                width: 240,
                height: 240,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 18),
            const CircularProgressIndicator(color: Color(0xFFFFD700)),
          ],
        ),
      ),
    );
  }
}

class MoneyBg extends StatefulWidget {
  final Widget child;
  const MoneyBg({super.key, required this.child});

  @override
  State<MoneyBg> createState() => MoneyBgState();
}

class MoneyBgState extends State<MoneyBg> with SingleTickerProviderStateMixin {
  late AnimationController ctrl;
  final List<List<dynamic>> pts = [];
  final rnd = Random();

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 14; i++) {
      pts.add([
        rnd.nextDouble(),
        rnd.nextDouble(),
        0.002 + rnd.nextDouble() * 0.003,
        rnd.nextBool() ? '🪙' : '💵'
      ]);
    }
    ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )
      ..addListener(() => setState(() {
            for (var e in pts) {
              e[1] = (e[1] as double) + (e[2] as double);
              if ((e[1] as double) > 1.05) {
                e[1] = -0.05;
                e[0] = rnd.nextDouble();
              }
            }
          }))
      ..repeat();
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = MediaQuery.of(context).size;
    return Stack(
      children: [
        Container(color: const Color(0xFF080808)),
        ...pts.map((e) => Positioned(
              left: (e[0] as double) * s.width,
              top: (e[1] as double) * s.height,
              child: Opacity(
                opacity: 0.16,
                child: Text(
                  e[3].toString(),
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            )),
        widget.child,
      ],
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  int tab = 0;
  bool active = false;
  bool isSaved = false;
  bool isAnalyzing = false;
  String mode = 'SANAL';
  String geminiKey = '';
  List<String> availableModels = [];
  int currentModelIndex = 0;
  String oandaId = '';
  String oandaToken = '';
  String exnessUrl = '';
  double balance = 10000.0;
  double lot = 0.05;
  String selectedTvSymbol = 'OANDA:XAUUSD';

  late TextEditingController geminiCtrl;
  late TextEditingController oandaIdCtrl;
  late TextEditingController oandaTokenCtrl;
  late TextEditingController exnessCtrl;
  late WebViewController tvController;

  final Map<String, List<Map<String, dynamic>>> pairs = {
    'Majör': [
      {'y': 'EURUSD=X', 'o': 'EUR_USD', 'm': 'EURUSD', 'tv': 'FX:EURUSD', 'name': 'EUR/USD', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'GBPUSD=X', 'o': 'GBP_USD', 'm': 'GBPUSD', 'tv': 'FX:GBPUSD', 'name': 'GBP/USD', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'JPY=X', 'o': 'USD_JPY', 'm': 'USDJPY', 'tv': 'FX:USDJPY', 'name': 'USD/JPY', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
    ],
    'Altın': [
      {'y': 'GC=F', 'o': 'XAU_USD', 'm': 'XAUUSD', 'tv': 'OANDA:XAUUSD', 'name': 'XAU/USD Altın', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'SI=F', 'o': 'XAG_USD', 'm': 'XAGUSD', 'tv': 'OANDA:XAGUSD', 'name': 'XAG/USD Gümüş', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': false},
      {'y': 'CL=F', 'o': 'WTICO_USD', 'm': 'USOIL', 'tv': 'TVC:USOIL', 'name': 'USOIL Petrol', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': false},
    ],
    'Egzotik': [
      {'y': 'TRY=X', 'o': 'USD_TRY', 'm': 'USDTRY', 'tv': 'FX:USDTRY', 'name': 'USD/TRY', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'GBPJPY=X', 'o': 'GBP_JPY', 'm': 'GBPJPY', 'tv': 'FX:GBPJPY', 'name': 'GBP/JPY', 'p': 0.0, 'prev': 0.0, 'chg': 0.0, 'trend': 'YATAY', 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
    ],
  };

  List<Map<String, dynamic>> trades = [];
  List<String> logs = ['BEKO TRADERS BOT hazır. Ayarlardan API Key girip onaylayın.'];
  Timer? priceTimer;
  Timer? aiTimer;

  @override
  void initState() {
    super.initState();
    geminiCtrl = TextEditingController();
    oandaIdCtrl = TextEditingController();
    oandaTokenCtrl = TextEditingController();
    exnessCtrl = TextEditingController();

    tvController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0A0A0A))
      ..loadHtmlString(_buildTradingViewHtml(selectedTvSymbol));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      updatePrices();
    });

    priceTimer = Timer.periodic(const Duration(seconds: 10), (t) {
      updatePrices();
    });

    aiTimer = Timer.periodic(const Duration(seconds: 45), (t) {
      if (active && !isAnalyzing) runAI();
    });
  }

  String _buildTradingViewHtml(String symbol) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    body, html { margin: 0; padding: 0; width: 100%; height: 100%; background-color: #0A0A0A; overflow: hidden; }
    #tvchart { width: 100%; height: 100%; }
  </style>
</head>
<body>
  <div id="tvchart"></div>
  <script type="text/javascript" src="https://s3.tradingview.com/tv.js"></script>
  <script type="text/javascript">
    new TradingView.widget({
      "autosize": true,
      "symbol": "$symbol",
      "interval": "5",
      "timezone": "Europe/Istanbul",
      "theme": "dark",
      "style": "1",
      "locale": "tr",
      "toolbar_bg": "#0A0A0A",
      "enable_publishing": false,
      "hide_side_toolbar": true,
      "allow_symbol_change": true,
      "container_id": "tvchart"
    });
  </script>
</body>
</html>
''';
  }

  void switchTvSymbol(String tvSymbol) {
    setState(() {
      selectedTvSymbol = tvSymbol;
      tab = 2;
    });
    tvController.loadHtmlString(_buildTradingViewHtml(tvSymbol));
  }

  @override
  void dispose() {
    priceTimer?.cancel();
    aiTimer?.cancel();
    geminiCtrl.dispose();
    oandaIdCtrl.dispose();
    oandaTokenCtrl.dispose();
    exnessCtrl.dispose();
    super.dispose();
  }

  void addLog(String t) => setState(() => logs.insert(
      0, '[${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}] $t'));

  void saveAndConfirmSettings() {
    setState(() {
      geminiKey = geminiCtrl.text.trim();
      oandaId = oandaIdCtrl.text.trim();
      oandaToken = oandaTokenCtrl.text.trim();
      exnessUrl = exnessCtrl.text.trim();
      availableModels = [];
      currentModelIndex = 0;
      isSaved = geminiKey.isNotEmpty;
    });

    if (geminiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Lütfen önce Gemini API Key girin!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    addLog('✅ Ayarlar onaylandı! Mod: $mode | Kota dostu toplu analiz aktif.');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Ayarlar ve API bilgileri başarıyla onaylandı!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  bool isInvalidTextModel(String name) {
    final lower = name.toLowerCase();
    return lower.contains('tts') ||
        lower.contains('audio') ||
        lower.contains('image') ||
        lower.contains('imagen') ||
        lower.contains('veo') ||
        lower.contains('embedding') ||
        lower.contains('aqa') ||
        lower.contains('bisect') ||
        lower.contains('robotics') ||
        lower.contains('latest');
  }

  Future<bool> loadAvailableModels(String key) async {
    if (availableModels.isNotEmpty) return true;
    try {
      final listUri = Uri.https(
        'generativelanguage.googleapis.com',
        '/v1beta/models',
        {'key': key},
      );
      final res = await http.get(listUri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final models = (data['models'] as List<dynamic>? ?? []);
        List<String> valid = [];

        for (var m in models) {
          final name = m['name']?.toString() ?? '';
          final methods = (m['supportedGenerationMethods'] as List<dynamic>? ?? []);
          if (methods.contains('generateContent') && !isInvalidTextModel(name) && name.contains('gemini')) {
            valid.add(name);
          }
        }

        valid.sort((a, b) {
          int score(String s) {
            if (s.contains('lite')) return 0;
            if (s.contains('2.5-flash')) return 1;
            if (s.contains('2.0-flash')) return 2;
            if (s.contains('flash')) return 3;
            return 4;
          }
          return score(a).compareTo(score(b));
        });

        if (valid.isNotEmpty) {
          availableModels = valid;
          currentModelIndex = 0;
          addLog('🔗 Aktif Model: ${availableModels[0].replaceFirst("models/", "")}');
          return true;
        }
      } else {
        final err = jsonDecode(res.body)['error']?['message'] ?? 'Geçersiz Anahtar';
        addLog('⚠️ API Anahtarı Hatası (${res.statusCode}): $err');
        setState(() => active = false);
      }
    } catch (e) {
      addLog('⚠️ Bağlantı hatası: İnternetinizi kontrol edin.');
    }
    return false;
  }

  Future<void> updatePrices() async {
    List<Future<void>> tasks = [];
    for (var list in pairs.values) {
      for (var item in list) {
        tasks.add(_fetchSinglePrice(item));
      }
    }
    await Future.wait(tasks);
  }

  Future<void> _fetchSinglePrice(Map<String, dynamic> item) async {
    try {
      final uri = Uri.https('query1.finance.yahoo.com', '/v8/finance/chart/${item['y']}');
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final meta = jsonDecode(res.body)['chart']['result'][0]['meta'];
        final p = (meta['regularMarketPrice'] as num).toDouble();
        final chartPrev = (meta['chartPreviousClose'] as num?)?.toDouble() ?? p;
        final oldP = (item['p'] as double);

        if (mounted) {
          setState(() {
            item['prev'] = oldP > 0 ? oldP : chartPrev;
            item['p'] = p;
            final basePrice = chartPrev > 0 ? chartPrev : p;
            final pctChange = basePrice > 0 ? ((p - basePrice) / basePrice) * 100 : 0.0;
            item['chg'] = pctChange;

            if (p > basePrice) {
              item['trend'] = 'YÜKSELİŞTE ▲';
            } else if (p < basePrice) {
              item['trend'] = 'DÜŞÜŞTE ▼';
            } else {
              item['trend'] = 'YATAY ▬';
            }

            for (var tr in trades) {
              if (tr['name'] == item['name']) {
                double d = tr['type'] == 'AL'
                    ? (p - (tr['entry'] as double))
                    : ((tr['entry'] as double) - p);
                String n = item['name'].toString();
                double mult = n.contains('JPY') || n.contains('TRY') || n.contains('Altın') ? 100 : 10000;
                tr['pnl'] = d * mult * (tr['lot'] as double);
              }
            }
          });
        }
      }
    } catch (e) {}
  }

  Future<void> runAI() async {
    final currentKey = geminiKey.isNotEmpty ? geminiKey : geminiCtrl.text.trim();
    if (currentKey.isEmpty) {
      addLog('⚠️ Önce Broker & AI sekmesinden Gemini API Key girip onaylayın!');
      setState(() => active = false);
      return;
    }

    isAnalyzing = true;
    try {
      final hasModels = await loadAvailableModels(currentKey);
      if (!hasModels || availableModels.isEmpty) return;

      List<Map<String, dynamic>> activeItems = [];
      for (var list in pairs.values) {
        for (var item in list) {
          if (item['on'] == true && (item['p'] as double) > 0) {
            activeItems.add(item);
          }
        }
      }

      if (activeItems.isEmpty) {
        addLog('⏳ Canlı kurların yüklenmesi bekleniyor...');
        return;
      }

      final marketSummary = activeItems
          .map((it) => '${it['name']}: ${it['p']} (${it['trend']})')
          .join(', ');

      final prompt =
          'Forex uzmanı olarak şu pariteleri analiz et: [$marketSummary]. '
          'Her biri için sadece JSON dizisi döndür, başka hiçbir açıklama yazma: '
          '[{"name":"EUR/USD","karar":"AL" veya "SAT" veya "BEKLE","neden":"3 kelimelik neden"}]';

      final modelPath = availableModels[currentModelIndex];
      final uri = Uri.https(
        'generativelanguage.googleapis.com',
        '/v1beta/$modelPath:generateContent',
        {'key': currentKey},
      );

      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ]
        }),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        String raw = jsonDecode(res.body)['candidates'][0]['content']['parts'][0]['text'];
        raw = raw.replaceAll('```json', '').replaceAll('```', '').trim();
        final List<dynamic> results = jsonDecode(raw);

        for (var j in results) {
          final pName = j['name']?.toString() ?? '';
          final karar = j['karar']?.toString().toUpperCase() ?? 'BEKLE';
          final neden = j['neden']?.toString() ?? 'İzleniyor';

          for (var item in activeItems) {
            if (item['name'] == pName) {
              setState(() {
                item['sig'] = karar;
                item['why'] = neden;
              });
              addLog('🤖 $pName -> $karar ($neden)');
              if ((karar == 'AL' || karar == 'SAT') &&
                  !trades.any((t) => t['name'] == pName)) {
                await openOrder(item, karar);
              }
            }
          }
        }
      } else if (res.statusCode == 429 || res.statusCode == 503) {
        final shortModel = modelPath.replaceFirst('models/', '');
        if (availableModels.length > 1) {
          currentModelIndex = (currentModelIndex + 1) % availableModels.length;
          final nextModel = availableModels[currentModelIndex].replaceFirst('models/', '');
          addLog('🔄 $shortModel yoğun (${res.statusCode}), yedek modele geçildi: $nextModel');
        } else {
          addLog('⏳ Kota/Yoğunluk (${res.statusCode}): 45 sn sonra tekrar denenecek.');
        }
      } else {
        final err = jsonDecode(res.body)['error']?['message'] ?? 'Hata';
        addLog('⚠️ AI Yanıt Hatası (${res.statusCode}): $err');
      }
    } catch (e) {
      addLog('⚠️ Analiz yenileniyor...');
    } finally {
      isAnalyzing = false;
    }
  }

  Future<void> openOrder(Map<String, dynamic> item, String side) async {
    if (mode == 'OANDA' && oandaId.isNotEmpty && oandaToken.isNotEmpty) {
      int units = (lot * 100000).toInt() * (side == 'AL' ? 1 : -1);
      final uri = Uri.https('api-fxpractice.oanda.com', '/v3/accounts/$oandaId/orders');
      final r = await http.post(
        uri,
        headers: {
          'Authorization': 'Bearer $oandaToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'order': {'units': '$units', 'instrument': item['o'], 'type': 'MARKET'}
        }),
      );
      if (r.statusCode == 201) {
        addLog('🚀 OANDA EMİR AÇILDI: ${item['name']} $side');
      } else {
        addLog('❌ OANDA Emir Hatası (${r.statusCode}): ID/Token kontrol edin.');
      }
    } else if (mode == 'EXNESS' && exnessUrl.isNotEmpty) {
      await http.post(
        Uri.parse('$exnessUrl/trade'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'symbol': item['m'],
          'action': side == 'AL' ? 'BUY' : 'SELL',
          'volume': lot,
        }),
      );
      addLog('🚀 EXNESS EMİR AÇILDI: ${item['name']} $side');
    } else {
      addLog('✅ SANAL EMİR AÇILDI: ${item['name']} $side ($lot Lot)');
    }
    setState(() => trades.insert(0, {
          'name': item['name'],
          'type': side,
          'entry': item['p'],
          'lot': lot,
          'pnl': 0.0,
        }));
  }

  @override
  Widget build(BuildContext context) {
    double pnl = trades.fold(0.0, (s, t) => s + (t['pnl'] as double));
    final screens = [
      homeView(pnl),
      pairsView(),
      tradingViewTab(),
      ordersView(),
      settingsView(),
    ];
    return MoneyBg(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.black87,
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset('assets/images/app_logo.png', width: 32, height: 32),
              ),
              const SizedBox(width: 10),
              const Text(
                'BEKO TRADERS BOT',
                style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                active ? '● AKTİF' : '● KAPALI',
                style: TextStyle(
                  color: active ? Colors.greenAccent : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          ],
        ),
        body: IndexedStack(
          index: tab,
          children: screens,
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: tab,
          onTap: (i) => setState(() => tab = i),
          backgroundColor: Colors.black,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFFFFD700),
          unselectedItemColor: const Color(0xFF8B7500),
          selectedFontSize: 11,
          unselectedFontSize: 10,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Kontrol'),
            BottomNavigationBarItem(icon: Icon(Icons.trending_up), label: 'Kurlar'),
            BottomNavigationBarItem(icon: Icon(Icons.candlestick_chart), label: 'Grafik TV'),
            BottomNavigationBarItem(icon: Icon(Icons.swap_vert), label: 'Emirler'),
            BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Broker & AI'),
          ],
        ),
      ),
    );
  }

  Widget cardBox(Widget child) => Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.82),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFD700), width: 1),
        ),
        child: child,
      );

  Widget homeView(double pnl) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          cardBox(Column(
            children: [
              Text('MOD: $mode ${isSaved ? "(ONAYLI ✓)" : "(ONAYSIZ)"}',
                  style: TextStyle(
                      color: isSaved ? Colors.greenAccent : const Color(0xFFDAA520),
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
              Text(
                'USD ${(balance + pnl).toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFFFFD700),
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Açık K/Z: ${pnl.toStringAsFixed(2)} USD',
                style: TextStyle(color: pnl >= 0 ? Colors.greenAccent : Colors.redAccent),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: active ? Colors.red : const Color(0xFFFFD700),
                  foregroundColor: active ? Colors.white : Colors.black,
                ),
                onPressed: () {
                  if (!active && geminiKey.isEmpty && geminiCtrl.text.trim().isEmpty) {
                    addLog('⚠️ Önce Broker & AI sekmesinden API Key girip onaylayın!');
                    setState(() => tab = 4);
                    return;
                  }
                  if (geminiKey.isEmpty) {
                    geminiKey = geminiCtrl.text.trim();
                    isSaved = true;
                  }
                  setState(() => active = !active);
                  if (active) {
                    addLog('▶️ AI toplu taraması başlatıldı (45 sn aralıkla).');
                    runAI();
                  } else {
                    addLog('⏹️ Bot durduruldu.');
                  }
                },
                child: Text(
                  active ? 'BOTU DURDUR' : 'OTOMATİK AL-SATI BAŞLAT',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              )
            ],
          )),
          cardBox(SizedBox(
            height: 250,
            child: ListView.builder(
              itemCount: logs.length,
              itemBuilder: (ctx, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  logs[i],
                  style: const TextStyle(color: Color(0xFFFFD700), fontSize: 13),
                ),
              ),
            ),
          )),
        ],
      );

  Widget pairsView() => DefaultTabController(
        length: pairs.keys.length,
        child: Column(
          children: [
            TabBar(
              labelColor: const Color(0xFFFFD700),
              indicatorColor: const Color(0xFFFFD700),
              tabs: pairs.keys.map((k) => Tab(text: k)).toList(),
            ),
            Expanded(
              child: TabBarView(
                children: pairs.values
                    .map((list) => ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: list.length,
                          itemBuilder: (ctx, i) {
                            final it = list[i];
                            final trend = it['trend'].toString();
                            final chg = (it['chg'] as double);
                            final isUp = trend.contains('YÜKSELİŞTE');
                            final isDown = trend.contains('DÜŞÜŞTE');
                            final trendColor = isUp
                                ? Colors.greenAccent
                                : (isDown ? Colors.redAccent : Colors.amber);

                            return cardBox(Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            it['name'].toString(),
                                            style: const TextStyle(
                                              color: Color(0xFFFFD700),
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: trendColor.withOpacity(0.18),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: trendColor, width: 0.8),
                                            ),
                                            child: Text(
                                              '$trend (${chg >= 0 ? "+" : ""}${chg.toStringAsFixed(2)}%)',
                                              style: TextStyle(
                                                color: trendColor,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Anlık Kur: ${it['p']}',
                                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        'AI Yorum: ${it['why']}',
                                        style: const TextStyle(
                                          color: Color(0xFFDAA520),
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () => switchTvSymbol(it['tv'].toString()),
                                        child: const Text(
                                          '📈 TradingView Canlı Grafiği Aç ->',
                                          style: TextStyle(
                                            color: Colors.lightBlueAccent,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    Text(
                                      it['sig'].toString(),
                                      style: TextStyle(
                                        color: it['sig'] == 'AL'
                                            ? Colors.greenAccent
                                            : (it['sig'] == 'SAT' ? Colors.redAccent : const Color(0xFFFFD700)),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Switch(
                                      value: it['on'] as bool,
                                      activeColor: const Color(0xFFFFD700),
                                      onChanged: (v) => setState(() => it['on'] = v),
                                    )
                                  ],
                                )
                              ],
                            ));
                          },
                        ))
                    .toList(),
              ),
            )
          ],
        ),
      );

  Widget tradingViewTab() {
    final quickSymbols = [
      {'label': 'Altın (XAU)', 'sym': 'OANDA:XAUUSD'},
      {'label': 'EUR/USD', 'sym': 'FX:EURUSD'},
      {'label': 'GBP/USD', 'sym': 'FX:GBPUSD'},
      {'label': 'USD/TRY', 'sym': 'FX:USDTRY'},
      {'label': 'USD/JPY', 'sym': 'FX:USDJPY'},
    ];

    return Column(
      children: [
        Container(
          height: 44,
          color: Colors.black,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            itemCount: quickSymbols.length,
            itemBuilder: (ctx, i) {
              final s = quickSymbols[i];
              final isSel = selectedTvSymbol == s['sym'];
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(s['label']!, style: TextStyle(fontSize: 12, color: isSel ? Colors.black : const Color(0xFFFFD700))),
                  selected: isSel,
                  selectedColor: const Color(0xFFFFD700),
                  backgroundColor: const Color(0xFF1A1A1A),
                  onSelected: (_) => switchTvSymbol(s['sym']!),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: WebViewWidget(controller: tvController),
        ),
      ],
    );
  }

  Widget ordersView() => trades.isEmpty
      ? const Center(
          child: Text('Açık pozisyon yok.', style: TextStyle(color: Color(0xFFFFD700))),
        )
      : ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: trades.length,
          itemBuilder: (ctx, i) {
            final t = trades[i];
            return cardBox(ListTile(
              title: Text(
                '${t['name']} (${t['type']})',
                style: const TextStyle(
                  color: Color(0xFFFFD700),
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Giriş: ${t['entry']} | K/Z: ${(t['pnl'] as double).toStringAsFixed(2)} USD',
                style: TextStyle(
                  color: (t['pnl'] as double) >= 0 ? Colors.greenAccent : Colors.redAccent,
                ),
              ),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => setState(() {
                  balance += (t['pnl'] as double);
                  trades.removeAt(i);
                }),
                child: const Text('KAPAT', style: TextStyle(color: Colors.white)),
              ),
            ));
          },
        );

  Widget settingsView() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          cardBox(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '1. GEMINI AI ANAHTARI',
                    style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold),
                  ),
                  if (isSaved)
                    const Text('ONAYLANDI ✓',
                        style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
              TextField(
                controller: geminiCtrl,
                style: const TextStyle(color: Color(0xFFFFD700)),
                decoration: const InputDecoration(
                  labelText: 'Gemini API Key',
                  labelStyle: TextStyle(color: Color(0xFFDAA520)),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '2. BROKER SEÇİMİ',
                style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold),
              ),
              DropdownButton<String>(
                value: mode,
                dropdownColor: Colors.black,
                style: const TextStyle(color: Color(0xFFFFD700)),
                items: const [
                  DropdownMenuItem(value: 'SANAL', child: Text('Dahili Canlı Sanal Kasa')),
                  DropdownMenuItem(value: 'OANDA', child: Text('OANDA Hesabım')),
                  DropdownMenuItem(value: 'EXNESS', child: Text('Exness / MT5 Köprüsü')),
                ],
                onChanged: (v) => setState(() => mode = v ?? 'SANAL'),
              ),
              if (mode == 'OANDA') ...[
                TextField(
                  controller: oandaIdCtrl,
                  style: const TextStyle(color: Color(0xFFFFD700)),
                  decoration: const InputDecoration(
                    labelText: 'OANDA Account ID',
                    labelStyle: TextStyle(color: Color(0xFFDAA520)),
                  ),
                ),
                TextField(
                  controller: oandaTokenCtrl,
                  style: const TextStyle(color: Color(0xFFFFD700)),
                  decoration: const InputDecoration(
                    labelText: 'OANDA Token',
                    labelStyle: TextStyle(color: Color(0xFFDAA520)),
                  ),
                ),
              ],
              if (mode == 'EXNESS')
                TextField(
                  controller: exnessCtrl,
                  style: const TextStyle(color: Color(0xFFFFD700)),
                  decoration: const InputDecoration(
                    labelText: 'Exness Köprü URL',
                    labelStyle: TextStyle(color: Color(0xFFDAA520)),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'Lot Miktarı: ${lot.toStringAsFixed(2)}',
                style: const TextStyle(color: Color(0xFFFFD700)),
              ),
              Slider(
                value: lot,
                min: 0.01,
                max: 1.0,
                activeColor: const Color(0xFFFFD700),
                onChanged: (v) => setState(() => lot = v),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD700),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: saveAndConfirmSettings,
                  icon: const Icon(Icons.check_circle),
                  label: const Text(
                    'AYARLARI KAYDET VE ONAYLA',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ))
        ],
      );
}
