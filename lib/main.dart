import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const GoldAIBotApp());

class GoldAIBotApp extends StatelessWidget {
  const GoldAIBotApp({super.key});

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
    for (int i = 0; i < 18; i++) {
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
                opacity: 0.22,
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

  late TextEditingController geminiCtrl;
  late TextEditingController oandaIdCtrl;
  late TextEditingController oandaTokenCtrl;
  late TextEditingController exnessCtrl;

  final Map<String, List<Map<String, dynamic>>> pairs = {
    'Majör': [
      {'y': 'EURUSD=X', 'o': 'EUR_USD', 'm': 'EURUSD', 'name': 'EUR/USD', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'GBPUSD=X', 'o': 'GBP_USD', 'm': 'GBPUSD', 'name': 'GBP/USD', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'JPY=X', 'o': 'USD_JPY', 'm': 'USDJPY', 'name': 'USD/JPY', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
    ],
    'Altın': [
      {'y': 'GC=F', 'o': 'XAU_USD', 'm': 'XAUUSD', 'name': 'XAU/USD Altın', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'SI=F', 'o': 'XAG_USD', 'm': 'XAGUSD', 'name': 'XAG/USD Gümüş', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': false},
      {'y': 'CL=F', 'o': 'WTICO_USD', 'm': 'USOIL', 'name': 'USOIL Petrol', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': false},
    ],
    'Egzotik': [
      {'y': 'TRY=X', 'o': 'USD_TRY', 'm': 'USDTRY', 'name': 'USD/TRY', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
      {'y': 'GBPJPY=X', 'o': 'GBP_JPY', 'm': 'GBPJPY', 'name': 'GBP/JPY', 'p': 0.0, 'sig': 'BEKLE', 'why': 'Hazır', 'on': true},
    ],
  };

  List<Map<String, dynamic>> trades = [];
  List<String> logs = ['Sistem hazır. Broker & AI sekmesinden anahtarları girip onaylayın.'];
  Timer? timer;

  @override
  void initState() {
    super.initState();
    geminiCtrl = TextEditingController();
    oandaIdCtrl = TextEditingController();
    oandaTokenCtrl = TextEditingController();
    exnessCtrl = TextEditingController();
    updatePrices();
    timer = Timer.periodic(const Duration(seconds: 15), (t) {
      updatePrices();
      if (active) runAI();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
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
      activeModelPath = '';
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

    addLog('✅ Ayarlar onaylandı! Mod: $mode | Metin modeli seçilecek.');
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
        lower.contains('robotics');
  }

  Future<String?> resolveBestModel(String key) async {
    if (activeModelPath.isNotEmpty) return activeModelPath;
    try {
      final listUri = Uri.https(
        'generativelanguage.googleapis.com',
        '/v1beta/models',
        {'key': key},
      );
      final res = await http.get(listUri);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final models = (data['models'] as List<dynamic>? ?? []);
        String? chosen;

        for (var m in models) {
          final name = m['name']?.toString() ?? '';
          final methods = (m['supportedGenerationMethods'] as List<dynamic>? ?? []);
          if (methods.contains('generateContent') && !isInvalidTextModel(name)) {
            if (name.contains('gemini-2.5-flash') || name.contains('gemini-2.0-flash') || name.contains('gemini-flash-latest')) {
              chosen = name;
              break;
            }
            if (name.contains('flash')) {
              chosen ??= name;
            }
          }
        }

        if (chosen == null) {
          for (var m in models) {
            final name = m['name']?.toString() ?? '';
            final methods = (m['supportedGenerationMethods'] as List<dynamic>? ?? []);
            if (methods.contains('generateContent') && !isInvalidTextModel(name) && name.contains('gemini')) {
              chosen = name;
              break;
            }
          }
        }

        if (chosen != null && chosen.isNotEmpty) {
          activeModelPath = chosen;
          addLog('🔗 Bağlanılan AI Modeli: ${chosen.replaceFirst("models/", "")}');
          return chosen;
        } else {
          addLog('⚠️ Uygun metin modeli bulunamadı.');
        }
      } else {
        final err = jsonDecode(res.body)['error']?['message'] ?? 'Geçersiz Anahtar';
        addLog('⚠️ API Anahtarı Reddedildi (${res.statusCode}): $err');
        setState(() => active = false);
        return null;
      }
    } catch (e) {
      addLog('⚠️ Bağlantı hatası: İnternetinizi kontrol edin.');
    }
    return null;
  }

  Future<void> updatePrices() async {
    for (var list in pairs.values) {
      for (var item in list) {
        try {
          final uri = Uri.https('query1.finance.yahoo.com', '/v8/finance/chart/${item['y']}');
          final res = await http.get(uri);
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            final p = (data['chart']['result'][0]['meta']['regularMarketPrice'] as num).toDouble();
            setState(() => item['p'] = p);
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
          }
        } catch (e) {}
      }
    }
  }

  Future<void> runAI() async {
    final currentKey = geminiKey.isNotEmpty ? geminiKey : geminiCtrl.text.trim();
    if (currentKey.isEmpty) {
      addLog('⚠️ Önce Broker & AI sekmesinden Gemini API Key girip onaylayın!');
      setState(() => active = false);
      return;
    }

    final modelPath = await resolveBestModel(currentKey);
    if (modelPath == null) return;

    for (var list in pairs.values) {
      for (var item in list) {
        if (!active) return;
        if (item['on'] == true && (item['p'] as double) > 0) {
          try {
            final prompt =
                'Forex uzmanı olarak ${item['name']} (fiyat: ${item['p']}) için teknik ve haber analizi yap. Sadece JSON ver: {"karar":"AL" veya "SAT" veya "BEKLE","neden":"4 kelimelik özet"}';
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
            );
            if (res.statusCode == 200) {
              String raw = jsonDecode(res.body)['candidates'][0]['content']['parts'][0]['text'];
              raw = raw.replaceAll('```json', '').replaceAll('```', '').trim();
              final j = jsonDecode(raw);
              setState(() {
                item['sig'] = j['karar'] ?? 'BEKLE';
                item['why'] = j['neden'] ?? 'İzleniyor';
              });
              addLog('🤖 ${item['name']} -> ${item['sig']} (${item['why']})');
              if ((item['sig'] == 'AL' || item['sig'] == 'SAT') &&
                  !trades.any((t) => t['name'] == item['name'])) {
                await openOrder(item, item['sig'].toString());
              }
            } else {
              final err = jsonDecode(res.body)['error']?['message'] ?? 'Hata';
              addLog('⚠️ AI Yanıt Hatası (${res.statusCode}): $err');
              activeModelPath = '';
              break;
            }
          } catch (e) {}
        }
      }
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
    final screens = [homeView(pnl), pairsView(), ordersView(), settingsView()];
    return MoneyBg(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.black87,
          title: const Text(
            'GOLD AI FOREX',
            style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold),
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
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Kontrol'),
            BottomNavigationBarItem(icon: Icon(Icons.candlestick_chart), label: 'Kurlar'),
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
          color: Colors.black.withOpacity(0.78),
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
                    setState(() => tab = 3);
                    return;
                  }
                  if (geminiKey.isEmpty) {
                    geminiKey = geminiCtrl.text.trim();
                    isSaved = true;
                  }
                  setState(() => active = !active);
                  if (active) {
                    addLog('▶️ AI taraması başlatıldı.');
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
                            return cardBox(Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      it['name'].toString(),
                                      style: const TextStyle(
                                        color: Color(0xFFFFD700),
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Kur: ${it['p']}',
                                      style: const TextStyle(color: Color(0xFFFFD700)),
                                    ),
                                    Text(
                                      'AI: ${it['why']}',
                                      style: const TextStyle(
                                        color: Color(0xFFDAA520),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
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
