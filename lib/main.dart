import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TmcellToleglerApp());
}

void playNotificationSound() {
  try {
    HapticFeedback.selectionClick();
    SystemSound.play(SystemSoundType.alert);
  } catch (_) {}
}

void playPaymentSuccessSound() {
  try {
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
  } catch (_) {}
}

class RemoteConfigService {
  static const String _configUrl =
      'https://raw.githubusercontent.com/Umit19/tmcell-tolegler/main/config.json';

  static Future> fetchConfig() async {
    final HttpClient client = HttpClient();
    try {
      client.connectionTimeout = const Duration(seconds: 6);
      final uri = Uri.parse(
        '$_configUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final request = await client.getUrl(uri);
      request.headers.set('Cache-Control', 'no-cache');
      final response = await request.close().timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final bodyStr = await response.transform(utf8.decoder).join();
        final decoded = jsonDecode(bodyStr);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    } catch (_) {
    } finally {
      client.close(force: true);
    }

    return {
      'aktif': true,
      'duyuru':
          'Üns beriň: Töleg geçireniňizde IBAN hasabyna ugradan çek/dekuwuny ibermegi ýatdan çykarmaň.',
      'whatsapp_numara': '905414509294',
      'manat_tl_kuru': 4.0,
    };
  }
}

Future<void> wpBildirimGonder({
  BuildContext? context,
  required String islem,
  required String tutar,
  required String not,
  bool gecseSuratIberilsin = false,
  String telefon = '905414509294',
}) async {
  playNotificationSound();

  final String cleanPhone = telefon.replaceAll(RegExp(r'[^0-9]'), '');
  final String targetPhone = cleanPhone.isEmpty ? '905414509294' : cleanPhone;
  final String suratDurumu = gecseSuratIberilsin
      ? 'HAWA (Islem bitende surat iber)'
      : 'Yok';

  final String mesaj =
      'Yeni Islem Talebi\n'
      'Islem: $islem\n'
      'Tutar: $tutar\n'
      'Surat iberilsin: $suratDurumu\n'
      'Not: $not';

  final Uri waUri = Uri.parse(
    'https://wa.me/$targetPhone?text=${Uri.encodeComponent(mesaj)}',
  );

  try {
    final bool launched = await launchUrl(
      waUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp acilmady. Baglanty rugsatlaryny barlaň.'),
        ),
      );
    }
  } catch (_) {
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp baglanyşygynda ýalňyşlyk ýüze çykdy.'),
        ),
      );
    }
  }
}

class TmcellToleglerApp extends StatelessWidget {
  const TmcellToleglerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TMCELL Tölegler',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16A34A)),
        useMaterial3: true,
      ),
      home: const AnaEkran(),
    );
  }
}

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  String bankName = 'Garanti';
  String accountHolder = 'UMYTJAN BALTAYEV';
  String ibanAccount = 'TR06 0006 2000 0050 0006 8977 73';
  String whatsappNumber = '905414509294';
  String activeAlertNotice =
      'Üns beriň: Töleg geçireniňizde IBAN hasabyna ugradan çek/dekuwuny ibermegi ýatdan çykarmaň.';
  bool showAlertBanner = true;
  bool soundEnabled = true;
  double manatTlKuru = 4.0;
  bool appActive = true;

  final TextEditingController _islemCtrl = TextEditingController(
    text: 'TMCELL Töleg',
  );
  final TextEditingController _tutarCtrl = TextEditingController();
  final TextEditingController _notCtrl = TextEditingController();
  bool _suratIberilsin = false;

  @override
  void initState() {
    super.initState();
    _yukleUzakAyarlar();
  }

  @override
  void dispose() {
    _islemCtrl.dispose();
    _tutarCtrl.dispose();
    _notCtrl.dispose();
    super.dispose();
  }

  Future<void> _yukleUzakAyarlar() async {
    final cfg = await RemoteConfigService.fetchConfig();
    if (!mounted) return;

    setState(() {
      if (cfg['aktif'] is bool) {
        appActive = cfg['aktif'] as bool;
      }

      final yeniDuyuru = cfg['duyuru']?.toString().trim();
      if (yeniDuyuru != null && yeniDuyuru.isNotEmpty) {
        activeAlertNotice = yeniDuyuru;
        showAlertBanner = true;
      }

      final yeniNo = cfg['whatsapp_numara']?.toString().trim();
      if (yeniNo != null && yeniNo.isNotEmpty) {
        whatsappNumber = yeniNo;
      }

      final yeniKur = cfg['manat_tl_kuru'];
      if (yeniKur is num && yeniKur > 0) {
        manatTlKuru = yeniKur.toDouble();
      }

      final ibanList = cfg['iban_bilgileri'];
      if (ibanList is List && ibanList.isNotEmpty && ibanList.first is Map) {
        final ilkIban = ibanList.first as Map;
        final b = ilkIban['banka']?.toString().trim();
        final h = ilkIban['ad_soyad']?.toString().trim();
        final i = ilkIban['iban']?.toString().trim();
        if (b != null && b.isNotEmpty) bankName = b;
        if (h != null && h.isNotEmpty) accountHolder = h;
        if (i != null && i.isNotEmpty) ibanAccount = i;
      }
    });
  }

  Future<void> _ayarlarPenceresiniAc() async {
    final bankCtrl = TextEditingController(text: bankName);
    final holderCtrl = TextEditingController(text: accountHolder);
    final ibanCtrl = TextEditingController(text: ibanAccount);
    final waCtrl = TextEditingController(text: whatsappNumber);
    final alertCtrl = TextEditingController(text: activeAlertNotice);
    bool alertVisible = showAlertBanner;
    bool soundOn = soundEnabled;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Sazlamalar',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bankCtrl,
                      decoration: const InputDecoration(labelText: 'Bank'),
                    ),
                    TextField(
                      controller: holderCtrl,
                      decoration: const InputDecoration(labelText: 'Ady / Familiýasy'),
                    ),
                    TextField(
                      controller: ibanCtrl,
                      decoration: const InputDecoration(labelText: 'IBAN'),
                    ),
                    TextField(
                      controller: waCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'WhatsApp'),
                    ),
                    TextField(
                      controller: alertCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Bildiriş / Duýduryş'),
                    ),
                    SwitchListTile(
                      value: alertVisible,
                      onChanged: (v) => setModalState(() => alertVisible = v),
                      title: const Text('Duýduryşy görkez'),
                    ),
                    SwitchListTile(
                      value: soundOn,
                      onChanged: (v) => setModalState(() => soundOn = v),
                      title: const Text('Ses / Titreşim'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          bankName = bankCtrl.text.trim();
                          accountHolder = holderCtrl.text.trim();
                          ibanAccount = ibanCtrl.text.trim();
                          whatsappNumber = waCtrl.text.trim();
                          activeAlertNotice = alertCtrl.text.trim();
                          showAlertBanner =
                              alertVisible && activeAlertNotice.isNotEmpty;
                          soundEnabled = soundOn;
                        });
                        if (soundEnabled) playPaymentSuccessSound();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Sakla'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double manatTutar =
        double.tryParse(_tutarCtrl.text.replaceAll(',', '.')) ?? 0;
    final double tlTutar = manatTutar * manatTlKuru;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TMCELL Tölegler'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _yukleUzakAyarlar,
            tooltip: 'Uzakdan täzele',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _ayarlarPenceresiniAc,
            tooltip: 'Sazlamalar',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!appActive)
            Card(
              color: Colors.red.shade50,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Hyzmat wagtlaýynça saklanyldy.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          if (showAlertBanner && activeAlertNotice.isNotEmpty)
            Card(
              color: Colors.amber.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(activeAlertNotice),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kurs: 1 TMT = ${manatTlKuru.toStringAsFixed(2)} TL'),
                  Text('Bank: $bankName — $accountHolder'),
                  SelectableText('IBAN: $ibanAccount'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _islemCtrl,
            decoration: const InputDecoration(
              labelText: 'Amal / Hyzmat',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tutarCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Mukdar (TMT)',
              helperText: 'Tahmini TL: ${tlTutar.toStringAsFixed(2)} TL',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notCtrl,
            decoration: const InputDecoration(
              labelText: 'Bellik / Telefon',
              border: OutlineInputBorder(),
            ),
          ),
          CheckboxListTile(
            value: _suratIberilsin,
            onChanged: (v) => setState(() => _suratIberilsin = v ?? false),
            title: const Text('Surat iberilsin'),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.send),
            label: const Text('WhatsApp ile Bildir'),
            onPressed: () {
              if (soundEnabled) playPaymentSuccessSound();
              wpBildirimGonder(
                context: context,
                islem: _islemCtrl.text.trim().isEmpty
                    ? 'Töleg'
                    : _islemCtrl.text.trim(),
                tutar:
                    '${_tutarCtrl.text.trim()} TMT (${tlTutar.toStringAsFixed(2)} TL)',
                not: _notCtrl.text.trim(),
                gecseSuratIberilsin: _suratIberilsin,
                telefon: whatsappNumber,
              );
            },
          ),
        ],
      ),
    );
  }
}
