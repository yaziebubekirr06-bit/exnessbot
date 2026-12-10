import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BekoTradersApp());

class BekoTradersApp extends StatelessWidget {
  const BekoTradersApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      ),
      home: const MainScreen(),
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
    for (int i = 0; i < 16; i++) {
      pts.add([
        rnd.nextDouble(),
        rnd.nextDouble(),
        0.002 + rnd.nextDouble() * 0.003,
        rnd.nextBool() ? '🪙' : '💵'
      ]);
    }
    ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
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
                opacity: 0.20,
                child: Text(
                  e[3].toString(),
                  style: const TextStyle(fontSize: 22),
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
  String mode = 'SANAL';
  String geminiKey = '';
  String activeModelPath = '';
  String oandaId = '';
  String oandaToken = '';
  String exnessUrl = '';
  double balance = 10000.0;
  double lot = 0.05;
  String selectedTvSymbol = 'FX:EURUSD';
  String selectedTvName = 'EUR/USD';
  String selectedIndicator = 'ALL';

  late WebViewController tvController;
  late TextEditingController geminiCtrl;
  late TextEditingController oandaIdCtrl;
  late TextEditingController oandaTokenCtrl;
  late TextEditingController exnessCtrl;

  final Map<String, List<Map<String, dynamic>>> pairs = {
    'Majör': [
      {'y': 'EURUSD=X', 'o': 'EUR_USD', 'm': 'EURUSD', 'tv': 'FX:EURUSD', 'name': 'EUR/USD', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'GBPUSD=X', 'o': 'GBP_USD', 'm': 'GBPUSD', 'tv': 'FX:GBPUSD', 'name': 'GBP/USD', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'JPY=X', 'o': 'USD_JPY', 'm': 'USDJPY', 'tv': 'FX:USDJPY', 'name': 'USD/JPY', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
    ],
    'Altın': [
      {'y': 'GC=F', 'o': 'XAU_USD', 'm': 'XAUUSD', 'tv': 'OANDA:XAUUSD', 'name': 'XAU/USD Altın', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'SI=F', 'o': 'XAG_USD', 'm': 'XAGUSD', 'tv': 'OANDA:XAGUSD', 'name': 'XAG/USD Gümüş', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': false},
      {'y': 'CL=F', 'o': 'WTICO_USD', 'm': 'USOIL', 'tv': 'TVC:USOIL', 'name': 'USOIL Petrol', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': false},
    ],
    'Egzotik': [
      {'y': 'TRY=X', 'o': 'USD_TRY', 'm': 'USDTRY', 'tv': 'FX:USDTRY', 'name': 'USD/TRY', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'GBPJPY=X', 'o': 'GBP_JPY', 'm': 'GBPJPY', 'tv': 'FX:GBPJPY', 'name': 'GBP/JPY', 'p': 0.0, 'chg': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
    ],
  };

  List<Map<String, dynamic>> trades = [];
  List<Map<String, dynamic>> closedTrades = [];
  List<String> logs = ['BEKO TRADERS BOT hazır.'];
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
      ..loadHtmlString(_buildTradingViewHtml(selectedTvSymbol, selectedIndicator));

    _loadSavedSettings();
    Future.microtask(() => updatePricesParallel());

    priceTimer = Timer.periodic(const Duration(seconds: 12), (t) {
      updatePricesParallel();
    });

    aiTimer = Timer.periodic(const Duration(seconds: 45), (t) {
      if (active) runBatchAI();
    });
  }

  Future<void> _loadSavedSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString('geminiKey') ?? '';
      final savedMode = prefs.getString('mode') ?? 'SANAL';
      final savedOandaId = prefs.getString('oandaId') ?? '';
      final savedOandaToken = prefs.getString('oandaToken') ?? '';
      final savedExnessUrl = prefs.getString('exnessUrl') ?? '';
      final savedLot = prefs.getDouble('lot') ?? 0.05;
      final savedBalance = prefs.getDouble('balance') ?? 10000.0;
      final savedHistory = prefs.getString('closedTrades') ?? '[]';

      final List<dynamic> decodedHist = jsonDecode(savedHistory);
      final List<Map<String, dynamic>> histList =
          decodedHist.map((e) => Map<String, dynamic>.from(e as Map)).toList();

      if (!mounted) return;
      setState(() {
        geminiKey = savedKey;
        mode = savedMode;
        oandaId = savedOandaId;
        oandaToken = savedOandaToken;
        exnessUrl = savedExnessUrl;
        lot = savedLot;
        balance = savedBalance;
        closedTrades = histList;

        geminiCtrl.text = savedKey;
        oandaIdCtrl.text = savedOandaId;
        oandaTokenCtrl.text = savedOandaToken;
        exnessCtrl.text = savedExnessUrl;
        isSaved = savedKey.isNotEmpty;
      });
      if (savedKey.isNotEmpty) {
        addLog('💾 Kayıtlı ayarlar ve işlem geçmişi yüklendi.');
      }
    } catch (e) {}
  }

  Future<void> _persistTradingState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('balance', balance);
      await prefs.setString('closedTrades', jsonEncode(closedTrades));
    } catch (e) {}
  }

  Future<void> _resetDemoAccount() async {
    setState(() {
      balance = 10000.0;
      trades.clear();
      closedTrades.clear();
    });
    await _persistTradingState();
    addLog('🔄 Sanal kasa (10.000 USD) ve geçmiş sıfırlandı.');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🔄 Sanal kasa ve işlem geçmişi sıfırlandı!'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  String _getStudiesJson(String ind) {
    switch (ind) {
      case 'RSI':
        return '["RSI@tv-basicstudies"]';
      case 'MACD':
        return '["MACD@tv-basicstudies"]';
      case 'BB':
        return '["BB@tv-basicstudies"]';
      case 'NONE':
        return '[]';
      case 'ALL':
      default:
        return '["RSI@tv-basicstudies", "MACD@tv-basicstudies", "BB@tv-basicstudies"]';
    }
  }

  String _buildTradingViewHtml(String symbol, String indicatorMode) {
    final studies = _getStudiesJson(indicatorMode);
    return '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<style>html, body { margin:0; padding:0; width:100%; height:100%; background:#0A0A0A; overflow:hidden; }</style>
</head>
<body>
<div class="tradingview-widget-container" style="height:100%;width:100%">
  <div id="tv_chart" style="height:100%;width:100%"></div>
  <script type="text/javascript" src="https://s3.tradingview.com/tv.js"></script>
  <script type="text/javascript">
  new TradingView.widget({
    "autosize": true,
    "symbol": "$symbol",
    "interval": "15",
    "timezone": "Europe/Istanbul",
    "theme": "dark",
    "style": "1",
    "locale": "tr",
    "enable_publishing": false,
    "hide_top_toolbar": false,
    "save_image": false,
    "studies": $studies,
    "container_id": "tv_chart"
  });
  </script>
</div>
</body>
</html>
''';
  }

  void openTvChart(String symbol, String name, [String? ind]) {
    final nextInd = ind ?? selectedIndicator;
    setState(() {
      selectedTvSymbol = symbol;
      selectedTvName = name;
      selectedIndicator = nextInd;
      tab = 2;
    });
    tvController.loadHtmlString(_buildTradingViewHtml(symbol, nextInd));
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

  Future<void> saveAndConfirmSettings() async {
    final k = geminiCtrl.text.trim();
    final oid = oandaIdCtrl.text.trim();
    final otk = oandaTokenCtrl.text.trim();
    String exu = exnessCtrl.text.trim();
    if (exu.endsWith('/al')) exu = exu.substring(0, exu.length - 3);
    if (exu.endsWith('/sat')) exu = exu.substring(0, exu.length - 4);
    if (exu.endsWith('/')) exu = exu.substring(0, exu.length - 1);

    setState(() {
      geminiKey = k;
      oandaId = oid;
      oandaToken = otk;
      exnessUrl = exu;
      exnessCtrl.text = exu;
      activeModelPath = '';
      isSaved = k.isNotEmpty;
    });

    if (k.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Lütfen önce Gemini API Key girin!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('geminiKey', k);
      await prefs.setString('mode', mode);
      await prefs.setString('oandaId', oid);
      await prefs.setString('oandaToken', otk);
      await prefs.setString('exnessUrl', exu);
      await prefs.setDouble('lot', lot);
    } catch (e) {}

    addLog('✅ Ayarlar kalıcı olarak kaydedildi! Mod: $mode');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Ayarlar telefon hafızasına kalıcı kaydedildi!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<List<String>> resolveCandidateModels(String key) async {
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
        final List<String> valid = [];
        for (var m in models) {
          final name = m['name']?.toString() ?? '';
          final lower = name.toLowerCase();
          final methods = (m['supportedGenerationMethods'] as List<dynamic>? ?? []);
          if (methods.contains('generateContent') &&
              !lower.contains('tts') &&
              !lower.contains('audio') &&
              !lower.contains('image') &&
              !lower.contains('embedding') &&
              !lower.contains('vision')) {
            if (lower.contains('lite') || lower.contains('flash')) {
              valid.insert(0, name);
            } else {
              valid.add(name);
            }
          }
        }
        return valid;
      }
    } catch (e) {}
    return ['models/gemini-2.5-flash-lite', 'models/gemini-2.5-flash', 'models/gemini-2.0-flash'];
  }

  Future<void> updatePricesParallel() async {
    final futures = <Future<void>>[];
    for (var list in pairs.values) {
      for (var item in list) {
        futures.add(_fetchSinglePrice(item));
      }
    }
    await Future.wait(futures);
  }

  Future<void> _fetchSinglePrice(Map<String, dynamic> item) async {
    try {
      final uri = Uri.https('query1.finance.yahoo.com', '/v8/finance/chart/${item['y']}');
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final meta = jsonDecode(res.body)['chart']['result'][0]['meta'];
        final p = (meta['regularMarketPrice'] as num).toDouble();
        final prev = (meta['chartPreviousClose'] as num?)?.toDouble() ?? p;
        final chgPct = prev > 0 ? ((p - prev) / prev) * 100.0 : 0.0;
        if (!mounted) return;
        setState(() {
          item['p'] = p;
          item['chg'] = chgPct;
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
    } catch (e) {}
  }

  Future<void> runBatchAI() async {
    final currentKey = geminiKey.isNotEmpty ? geminiKey : geminiCtrl.text.trim();
    if (currentKey.isEmpty) {
      addLog('⚠️ Önce Broker & AI sekmesinden Gemini API Key girin!');
      setState(() => active = false);
      return;
    }

    final activeItems = <Map<String, dynamic>>[];
    for (var list in pairs.values) {
      for (var item in list) {
        if (item['on'] == true && (item['p'] as double) > 0) {
          activeItems.add(item);
        }
      }
    }
    if (activeItems.isEmpty) {
      addLog('⏳ Canlı fiyatlar bekleniyor...');
      return;
    }

    final candidates = activeModelPath.isNotEmpty
        ? [activeModelPath]
        : await resolveCandidateModels(currentKey);

    final summaryList = activeItems
        .map((e) => '${e['name']}: fiyat=${e['p']}, değişim=%${(e['chg'] as double).toStringAsFixed(2)}')
        .join(' | ');

    final prompt =
        'Forex uzmanı olarak şu pariteleri analiz et: [$summaryList]. Her biri için sadece JSON dizisi döndür, başka yazı yazma: [{"name":"PARITE_ADI","karar":"AL" veya "SAT" veya "BEKLE","neden":"3 kelimelik özet"}]';

    for (final modelPath in candidates) {
      if (!active) return;
      try {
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
        ).timeout(const Duration(seconds: 20));

        if (res.statusCode == 200) {
          activeModelPath = modelPath;
          String raw = jsonDecode(res.body)['candidates'][0]['content']['parts'][0]['text'];
          raw = raw.replaceAll('```json', '').replaceAll('```', '').trim();
          final List<dynamic> results = jsonDecode(raw);
          for (var r in results) {
            final rName = r['name']?.toString() ?? '';
            final karar = r['karar']?.toString() ?? 'BEKLE';
            final neden = r['neden']?.toString() ?? 'İzleniyor';
            for (var item in activeItems) {
              if (item['name'] == rName) {
                setState(() {
                  item['sig'] = karar;
                  item['why'] = neden;
                });
                addLog('🤖 $rName -> $karar ($neden)');
                if ((karar == 'AL' || karar == 'SAT') &&
                    !trades.any((t) => t['name'] == rName)) {
                  await openOrder(item, karar);
                }
              }
            }
          }
          return;
        } else if (res.statusCode == 429 || res.statusCode == 503) {
          activeModelPath = '';
          continue;
        } else {
          final err = jsonDecode(res.body)['error']?['message'] ?? 'Hata';
          addLog('⚠️ AI Hatası (${res.statusCode}): $err');
          return;
        }
      } catch (e) {}
    }
    addLog('⏳ Ücretsiz API kotası veya yoğunluk nedeniyle 45 sn bekleniyor...');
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
        addLog('❌ OANDA Emir Hatası (${r.statusCode})');
      }
    } else if (mode == 'EXNESS' && exnessUrl.isNotEmpty) {
      try {
        final actionPath = side == 'AL' ? 'al' : 'sat';
        final cleanBase = exnessUrl.endsWith('/')
            ? exnessUrl.substring(0, exnessUrl.length - 1)
            : exnessUrl;
        final triggerUri = Uri.parse('$cleanBase/$actionPath');
        final r = await http.get(triggerUri).timeout(const Duration(seconds: 10));
        if (r.statusCode == 200) {
          addLog('🚀 EXNESS MAKRO TETİKLENDİ: ${item['name']} $side (/$actionPath)');
        } else {
          addLog('⚠️ Exness Köprü Yanıtı (${r.statusCode})');
        }
      } catch (e) {
        addLog('❌ Exness Köprü Bağlantı Hatası: $e');
      }
    } else {
      addLog('✅ SANAL EMİR AÇILDI: ${item['name']} $side ($lot Lot)');
    }
    final nowStr = '${DateTime.now().day.toString().padLeft(2, '0')}.${DateTime.now().month.toString().padLeft(2, '0')} ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}';
    setState(() => trades.insert(0, {
          'name': item['name'],
          'type': side,
          'entry': item['p'],
          'lot': lot,
          'pnl': 0.0,
          'openTime': nowStr,
        }));
  }

  void closeTradeAt(int i) {
    final t = trades[i];
    final double realizedPnl = (t['pnl'] as double);
    final String closeTime =
        '${DateTime.now().day.toString().padLeft(2, '0')}.${DateTime.now().month.toString().padLeft(2, '0')} ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}';

    double exitPrice = (t['entry'] as double);
    for (var list in pairs.values) {
      for (var it in list) {
        if (it['name'] == t['name']) {
          exitPrice = (it['p'] as double);
        }
      }
    }

    setState(() {
      balance += realizedPnl;
      closedTrades.insert(0, {
        'name': t['name'],
        'type': t['type'],
        'entry': t['entry'],
        'exit': exitPrice,
        'lot': t['lot'],
        'pnl': realizedPnl,
        'closeTime': closeTime,
      });
      trades.removeAt(i);
    });

    addLog('🏁 İŞLEM KAPATILDI: ${t['name']} (${realizedPnl >= 0 ? "+" : ""}${realizedPnl.toStringAsFixed(2)} USD)');
    _persistTradingState();
  }

  @override
  Widget build(BuildContext context) {
    double pnl = trades.fold(0.0, (s, t) => s + (t['pnl'] as double));
    final screens = [homeView(pnl), pairsView(), tvChartView(), ordersView(), settingsView()];
    return MoneyBg(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.black87,
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset('assets/images/app_logo.png', width: 32, height: 32, fit: BoxFit.cover),
              ),
              const SizedBox(width: 8),
              const Text(
                'BEKO TRADERS BOT',
                style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 16),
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
        body: screens[tab],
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
            BottomNavigationBarItem(icon: Icon(Icons.candlestick_chart), label: 'Kurlar'),
            BottomNavigationBarItem(icon: Icon(Icons.show_chart), label: 'Grafik TV'),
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
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/images/app_logo.png', width: 68, height: 68, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
              Text('MOD: $mode ${isSaved ? "(KALICI ONAYLI ✓)" : "(ONAYSIZ)"}',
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
                    addLog('▶️ Toplu AI taraması başlatıldı (45 sn aralık).');
                    runBatchAI();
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
            height: 230,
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
                            final double chg = (it['chg'] as double?) ?? 0.0;
                            final bool isUp = chg >= 0;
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
                                              color: isUp ? Colors.green.withOpacity(0.25) : Colors.red.withOpacity(0.25),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: isUp ? Colors.greenAccent : Colors.redAccent, width: 0.8),
                                            ),
                                            child: Text(
                                              isUp
                                                  ? 'YÜKSELİŞTE ▲ (+${chg.toStringAsFixed(2)}%)'
                                                  : 'DÜŞÜŞTE ▼ (${chg.toStringAsFixed(2)}%)',
                                              style: TextStyle(
                                                color: isUp ? Colors.greenAccent : Colors.redAccent,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Anlık Kur: ${it['p']}',
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        'AI: ${it['why']}',
                                        style: const TextStyle(color: Color(0xFFDAA520), fontSize: 12),
                                      ),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: () => openTvChart(it['tv'].toString(), it['name'].toString()),
                                        child: const Text(
                                          '📈 TradingView + İndikatörleri Aç ->',
                                          style: TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    Text(
                                      it['sig'].toString(),
                                      style: const TextStyle(
                                        color: Color(0xFFFFD700),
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

  Widget tvChartView() => Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: Colors.black87,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                DropdownButton<String>(
                  value: selectedTvSymbol,
                  dropdownColor: Colors.black,
                  style: const TextStyle(color: Color(0xFFFFD700), fontSize: 13, fontWeight: FontWeight.bold),
                  items: const [
                    DropdownMenuItem(value: 'FX:EURUSD', child: Text('EUR/USD')),
                    DropdownMenuItem(value: 'FX:GBPUSD', child: Text('GBP/USD')),
                    DropdownMenuItem(value: 'FX:USDJPY', child: Text('USD/JPY')),
                    DropdownMenuItem(value: 'OANDA:XAUUSD', child: Text('XAU/USD Altın')),
                    DropdownMenuItem(value: 'OANDA:XAGUSD', child: Text('XAG/USD Gümüş')),
                    DropdownMenuItem(value: 'TVC:USOIL', child: Text('USOIL Petrol')),
                    DropdownMenuItem(value: 'FX:USDTRY', child: Text('USD/TRY')),
                    DropdownMenuItem(value: 'FX:GBPJPY', child: Text('GBP/JPY')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      openTvChart(val, val.split(':').last);
                    }
                  },
                ),
                DropdownButton<String>(
                  value: selectedIndicator,
                  dropdownColor: Colors.black,
                  style: const TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold),
                  items: const [
                    DropdownMenuItem(value: 'ALL', child: Text('📊 RSI + MACD + BB')),
                    DropdownMenuItem(value: 'RSI', child: Text('📈 Sadece RSI')),
                    DropdownMenuItem(value: 'MACD', child: Text('📉 Sadece MACD')),
                    DropdownMenuItem(value: 'BB', child: Text('〰️ Bollinger Bantları')),
                    DropdownMenuItem(value: 'NONE', child: Text('🕯️ Sade Mum Grafik')),
                  ],
                  onChanged: (ind) {
                    if (ind != null) {
                      openTvChart(selectedTvSymbol, selectedTvName, ind);
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(child: WebViewWidget(controller: tvController)),
        ],
      );

  Widget ordersView() {
    final double totalRealizedPnl =
        closedTrades.fold(0.0, (sum, item) => sum + ((item['pnl'] as num?)?.toDouble() ?? 0.0));
    final int totalCount = closedTrades.length;
    final int winCount =
        closedTrades.where((item) => ((item['pnl'] as num?)?.toDouble() ?? 0.0) > 0).length;
    final double winRate = totalCount > 0 ? (winCount / totalCount) * 100.0 : 0.0;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            labelColor: const Color(0xFFFFD700),
            indicatorColor: const Color(0xFFFFD700),
            tabs: [
              Tab(text: 'AÇIK EMİRLER (${trades.length})'),
              Tab(text: 'GEÇMİŞ & RAPOR (${closedTrades.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                trades.isEmpty
                    ? const Center(
                        child: Text('Açık pozisyon yok.', style: TextStyle(color: Color(0xFFFFD700))),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: trades.length,
                        itemBuilder: (ctx, i) {
                          final t = trades[i];
                          final String openStr = (t['openTime'] ?? '-').toString();
                          final String pnlStr = (t['pnl'] as double).toStringAsFixed(2);
                          return cardBox(ListTile(
                            title: Text(
                              '${t['name']} (${t['type']} - ${t['lot']} Lot)',
                              style: const TextStyle(
                                color: Color(0xFFFFD700),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              'Giriş: ${t['entry']} | Açılış: $openStr | K/Z: $pnlStr USD',
                              style: TextStyle(
                                color: (t['pnl'] as double) >= 0 ? Colors.greenAccent : Colors.redAccent,
                              ),
                            ),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              onPressed: () => closeTradeAt(i),
                              child: const Text('KAPAT', style: TextStyle(color: Colors.white)),
                            ),
                          ));
                        },
                      ),
                ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    cardBox(Column(
                      children: [
                        const Text(
                          '📊 KÂR / ZARAR PERFORMANS RAPORU',
                          style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                const Text('Net K/Z', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                Text(
                                  '${totalRealizedPnl >= 0 ? "+" : ""}${totalRealizedPnl.toStringAsFixed(2)} USD',
                                  style: TextStyle(
                                    color: totalRealizedPnl >= 0 ? Colors.greenAccent : Colors.redAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                const Text('Başarı Oranı', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                Text(
                                  '%${winRate.toStringAsFixed(1)}',
                                  style: const TextStyle(
                                    color: Colors.cyanAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                const Text('Kârlı / Toplam', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                Text(
                                  '$winCount / $totalCount',
                                  style: const TextStyle(
                                    color: Color(0xFFFFD700),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    )),
                    if (closedTrades.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('Henüz kapatılmış işlem geçmişi yok.', style: TextStyle(color: Color(0xFFDAA520))),
                        ),
                      )
                    else
                      ...closedTrades.map((ct) {
                        final double pVal = (ct['pnl'] as num?)?.toDouble() ?? 0.0;
                        final bool isProfit = pVal >= 0;
                        return cardBox(Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${ct['name']} (${ct['type']} - ${ct['lot']} Lot)',
                                  style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Giriş: ${ct['entry']} -> Çıkış: ${ct['exit']}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                                Text(
                                  'Kapanış: ${ct['closeTime']}',
                                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                                ),
                              ],
                            ),
                            Text(
                              '${isProfit ? "+" : ""}${pVal.toStringAsFixed(2)} USD',
                              style: TextStyle(
                                color: isProfit ? Colors.greenAccent : Colors.redAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ));
                      }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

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
                    const Text('KALICI KAYITLI ✓',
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
                    labelText: 'MacroDroid Ana URL (Sonunda /al olmadan)',
                    hintText: 'https://trigger.macrodroid.com/xxxx',
                    hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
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
                    'AYARLARI KALICI KAYDET VE ONAYLA',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                  ),
                  onPressed: _resetDemoAccount,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('SANAL KASAYI VE GEÇMİŞİ SIFIRLA (10.000 USD)'),
                ),
              ),
            ],
          ))
        ],
      );
}
