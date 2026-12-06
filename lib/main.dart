import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TizToleDarkApp());
}

const String kVarsayilanOnayKodu = '9294';

class BildirimKaydi {
  final String id;
  final String baslik;
  final String tarihSaat;
  final String telefon;
  final String miktarManat;
  final String tutarTl;
  final String notMetni;
  bool odemeYapildiBeyani;
  String durum; // 'Beklemede', 'Tamamlandı', 'Reddedildi'
  bool okundu;

  BildirimKaydi({
    required this.id,
    required this.baslik,
    required this.tarihSaat,
    required this.telefon,
    required this.miktarManat,
    required this.tutarTl,
    required this.notMetni,
    this.odemeYapildiBeyani = true,
    this.durum = 'Beklemede',
    this.okundu = false,
  });
}

String _simdiTarihSaat() {
  final DateTime now = DateTime.now();
  const List<String> aylar = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
  final String gun = now.day.toString().padLeft(2, '0');
  final String ay = aylar[(now.month - 1).clamp(0, 11)];
  final String yil = now.year.toString();
  final String saat = now.hour.toString().padLeft(2, '0');
  final String dakika = now.minute.toString().padLeft(2, '0');
  return '$gun $ay $yil, $saat:$dakika';
}

void playTone({
  required bool enabled,
  required String toneStyle,
  bool isSuccess = false,
}) {
  if (!enabled) return;
  try {
    switch (toneStyle) {
      case 'Klasik Bildirim':
      case 'Klasik duýduryş':
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        break;
      case 'Yumuşak Tık':
      case 'Ýumşak ses':
        HapticFeedback.lightImpact();
        SystemSound.play(SystemSoundType.click);
        break;
      case 'Varsayılan':
      case 'Adaty':
      default:
        if (isSuccess) {
          HapticFeedback.mediumImpact();
          SystemSound.play(SystemSoundType.click);
        } else {
          HapticFeedback.selectionClick();
          SystemSound.play(SystemSoundType.alert);
        }
        break;
    }
  } catch (_) {}
}

String normalizeTrPhone(String raw) {
  String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '905414509294';
  if (digits.startsWith('0') && digits.length == 11) {
    digits = '9$digits';
  } else if (digits.length == 10 && digits.startsWith('5')) {
    digits = '90$digits';
  }
  return digits;
}

double hesaplaManatToTl(double manat, {double varsayilanKur = 4.0}) {
  if (manat <= 0) return 0;

  final Map<int, double> sabitFiyatlar = {
    10: 40,
    20: 80,
    30: 115,
    40: 150,
    50: 160,
    100: 320,
    200: 615,
    300: 920,
    400: 1210,
    500: 1500,
  };

  if (manat % 1 == 0 && sabitFiyatlar.containsKey(manat.toInt())) {
    return sabitFiyatlar[manat.toInt()]!;
  }

  if (manat <= 20) {
    return manat * varsayilanKur;
  } else if (manat < 30) {
    return 80 + (manat - 20) * 3.5;
  } else if (manat < 40) {
    return 115 + (manat - 30) * 3.5;
  } else if (manat < 50) {
    return 150 + (manat - 40) * 1.0;
  } else if (manat < 100) {
    return 160 + (manat - 50) * 3.2;
  } else if (manat < 200) {
    return 320 + (manat - 100) * 2.95;
  } else if (manat < 300) {
    return 615 + (manat - 200) * 3.05;
  } else if (manat < 400) {
    return 920 + (manat - 300) * 2.90;
  } else if (manat < 500) {
    return 1210 + (manat - 400) * 2.90;
  } else {
    return 1500 + (manat - 500) * 3.0;
  }
}

double hesaplaBeletFilmToTl(double manat) {
  if (manat <= 0) return 0;

  final Map<int, double> beletFiyatlar = {
    50: 170,
    100: 340,
    150: 495,
    200: 665,
  };

  if (manat % 1 == 0 && beletFiyatlar.containsKey(manat.toInt())) {
    return beletFiyatlar[manat.toInt()]!;
  }

  if (manat <= 100) {
    return manat * 3.4;
  } else if (manat < 150) {
    return 340 + (manat - 100) * 3.1;
  } else if (manat < 200) {
    return 495 + (manat - 150) * 3.4;
  } else {
    return 665 + (manat - 200) * 3.325;
  }
}

double hesaplaAlemTvToTl(double manat) {
  if (manat <= 0) return 0;
  return manat * 4.2;
}

double hesaplaTerminalToTl(double manat) {
  if (manat <= 0) return 0;
  return manat * 3.4;
}

double hesaplaWiFiToTl(double manat) {
  if (manat <= 0) return 0;

  final Map<int, double> wifiFiyatlar = {
    50: 170,
    100: 340,
    150: 500,
    200: 660,
    250: 830,
  };

  if (manat % 1 == 0 && wifiFiyatlar.containsKey(manat.toInt())) {
    return wifiFiyatlar[manat.toInt()]!;
  }

  if (manat <= 100) {
    return manat * 3.4;
  } else if (manat < 150) {
    return 340 + (manat - 100) * 3.2;
  } else if (manat < 200) {
    return 500 + (manat - 150) * 3.2;
  } else if (manat < 250) {
    return 660 + (manat - 200) * 3.4;
  } else {
    return 830 + (manat - 250) * 3.32;
  }
}

String formatTl(double tl) {
  if (tl % 1 == 0) {
    final String s = tl.toInt().toString();
    final StringBuffer buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        buf.write('.');
      }
      buf.write(s[i]);
    }
    return '${buf.toString()} ₺';
  }
  return '${tl.toStringAsFixed(2)} ₺';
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
        if (decoded is Map) {
          return decoded.map(
            (key, value) => MapEntry(key.toString(), value),
          );
        }
      }
    } catch (_) {
    } finally {
      client.close(force: true);
    }

    return <String, dynamic>{
      'aktif': true,
      'duyuru':
          'Üns beriň: Töleg geçireniňizde IBAN hasabyna ugradan çek/dekuwuny ibermegi ýatdan çykarmaň.',
      'whatsapp_numara': '05414509294',
      'onay_kodu': kVarsayilanOnayKodu,
      'odeme_zorunlu': true,
      'onay_zorunlu': true,
      'manat_tl_kuru': 4.0,
    };
  }
}

Future<void> wpBildirimGonder({
  BuildContext? context,
  required String islem,
  required String tutar,
  required String not,
  bool odemeYapildi = true,
  bool gecseSuratIberilsin = false,
  String telefon = '05414509294',
  bool soundEnabled = true,
  String toneStyle = 'Varsayılan',
  String lang = 'Türkçe',
  void Function(BildirimKaydi yeniKayit)? onKayitOlustur,
  String? musteriTelefonu,
  String miktarManat = '-',
  String tutarTl = '-',
}) async {
  playTone(enabled: soundEnabled, toneStyle: toneStyle, isSuccess: false);
  final bool tr = lang == 'Türkçe';

  if (!odemeYapildi) {
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr
                ? 'Ödeme yapılmadan işlem bildirimi gönderilemez. Önce IBAN ödemesini onaylayın.'
                : 'Töleg geçirilmän amal ugradylyp bilinmez. Ilki IBAN tölegini tassyklaň.',
          ),
        ),
      );
    }
    return;
  }

  final String kayitId = DateTime.now().microsecondsSinceEpoch.toString();

  if (onKayitOlustur != null) {
    onKayitOlustur(
      BildirimKaydi(
        id: kayitId,
        baslik: islem,
        tarihSaat: _simdiTarihSaat(),
        telefon: musteriTelefonu ?? not,
        miktarManat: miktarManat,
        tutarTl: tutarTl,
        notMetni: not,
        odemeYapildiBeyani: true,
        durum: 'Beklemede',
        okundu: false,
      ),
    );
  }

  final String targetPhone = normalizeTrPhone(telefon);
  final String suratDurumu = gecseSuratIberilsin
      ? (tr
          ? 'EVET (İşlem bitince görsel gönder)'
          : 'HAWA (Amal gutaransoň surat iber)')
      : (tr ? 'Hayır' : 'Ýok');

  final String mesaj = tr
      ? 'ALI TÖLEG — ÖDEME & İŞLEM ONAY TALEBİ\n'
          'Talep Kodu: #$kayitId\n'
          'İşlem: $islem\n'
          'Tutar: $tutar\n'
          'Ödeme Beyanı: IBAN ödemesi yapıldı (Uzaktan onay bekleniyor)\n'
          'Görsel gönderilsin: $suratDurumu\n'
          'Not: $not'
      : 'ALI TÖLEG — TÖLEG WE AMAL TASSYKLAÝYŞ HAÝYŞY\n'
          'Haýyş kody: #$kayitId\n'
          'Amal: $islem\n'
          'Mukdar: $tutar\n'
          'Töleg: IBAN tölegi geçirildi (Uzakdan tassyklanmagyna garaşylýar)\n'
          'Surat ugradylsynmy: $suratDurumu\n'
          'Bellik: $not';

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
        SnackBar(
          content: Text(
            tr
                ? 'WhatsApp Business açılmadı. Bağlantı izinlerini kontrol edin.'
                : 'WhatsApp Business açylmady. Baglanyşyk rugsatlaryny barlaň.',
          ),
        ),
      );
    }
  } catch (_) {
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr
                ? 'WhatsApp bağlantısında hata oluştu.'
                : 'WhatsApp baglanyşygynda säwlik ýüze çykdy.',
          ),
        ),
      );
    }
  }
}

class TizToleDarkApp extends StatelessWidget {
  const TizToleDarkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ali töleg',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF07080A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF22C55E),
          surface: Color(0xFF121418),
        ),
        useMaterial3: true,
      ),
      home: const GirisEkrani(),
    );
  }
}

class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  String selectedLanguage = 'Türkçe';
  String girisYontemi = 'gmail';
  final TextEditingController _adCtrl = TextEditingController();
  final TextEditingController _gmailCtrl = TextEditingController();
  final TextEditingController _telefonCtrl = TextEditingController();
  String? hataMesaji;

  @override
  void dispose() {
    _adCtrl.dispose();
    _gmailCtrl.dispose();
    _telefonCtrl.dispose();
    super.dispose();
  }

  void _girisYap() {
    final bool tr = selectedLanguage == 'Türkçe';
    final String ad = _adCtrl.text.trim().isEmpty
        ? (tr ? 'Müşteri' : 'Müşderi')
        : _adCtrl.text.trim();
    final String gmail = _gmailCtrl.text.trim();
    final String hamTel = _telefonCtrl.text.trim();
    final String rakamTel = hamTel.replaceAll(RegExp(r'[^0-9]'), '');

    if (girisYontemi == 'gmail') {
      if (gmail.isEmpty || !gmail.contains('@')) {
        setState(() {
          hataMesaji = tr
              ? 'Lütfen geçerli bir Gmail / e-posta adresi girin.'
              : 'Dogry Gmail / e-poçta salgysyny giriziň.';
        });
        return;
      }
    } else {
      if (rakamTel.length < 7) {
        setState(() {
          hataMesaji = tr
              ? 'Lütfen geçerli bir telefon numarası girin.'
              : 'Dogry telefon belgisini giriziň.';
        });
        return;
      }
    }

    playTone(enabled: true, toneStyle: 'Varsayılan', isSuccess: true);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AnaEkran(
          musteriAdi: ad,
          musteriGmail: gmail.isNotEmpty ? gmail : 'musteri@gmail.com',
          musteriTelefon: hamTel.isNotEmpty ? hamTel : '+905414509294',
          girisYontemi: girisYontemi,
          baslangicDili: selectedLanguage,
        ),
      ),
    );
  }

  Widget _dilSecimButonu(String dilKodu, String etiket) {
    final bool secili = selectedLanguage == dilKodu;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        setState(() {
          selectedLanguage = dilKodu;
          hataMesaji = null;
        });
        playTone(enabled: true, toneStyle: 'Varsayılan', isSuccess: false);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: secili ? const Color(0xFF16A34A) : const Color(0xFF101319),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: secili ? const Color(0xFF22C55E) : const Color(0xFF232833),
          ),
        ),
        child: Text(
          etiket,
          style: TextStyle(
            color: secili ? Colors.white : const Color(0xFF9CA3AF),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = selectedLanguage == 'Türkçe';
    final bool isGmail = girisYontemi == 'gmail';

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _dilSecimButonu('Türkçe', 'Türkçe'),
                const SizedBox(width: 8),
                _dilSecimButonu('Türkmençe', 'Türkmençe'),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF12161E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF28303F)),
                ),
                child: const Center(
                  child: Text(
                    'AT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Ali töleg Giriş',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                tr
                    ? 'Gmail veya telefon numaranız ile devam edin'
                    : 'Gmail ýa-da telefon belgiňiz bilen dowam ediň',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF101319),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1F2430)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => setState(() {
                        girisYontemi = 'gmail';
                        hataMesaji = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: isGmail
                              ? const Color(0xFF1C222D)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.mail_outline,
                              size: 18,
                              color: isGmail
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFF9CA3AF),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              tr ? 'Gmail ile Giriş' : 'Gmail bilen giriş',
                              style: TextStyle(
                                color: isGmail
                                    ? Colors.white
                                    : const Color(0xFF9CA3AF),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => setState(() {
                        girisYontemi = 'telefon';
                        hataMesaji = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: !isGmail
                              ? const Color(0xFF1C222D)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.phone_android,
                              size: 18,
                              color: !isGmail
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFF9CA3AF),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              tr ? 'Telefon ile Giriş' : 'Telefon bilen giriş',
                              style: TextStyle(
                                color: !isGmail
                                    ? Colors.white
                                    : const Color(0xFF9CA3AF),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1117),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1D222D)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _adCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: tr
                          ? 'Ad Soyad (İsteğe bağlı)'
                          : 'Ady Familiýasy (Islege görä)',
                      prefixIcon: const Icon(Icons.person_outline,
                          color: Color(0xFF9CA3AF)),
                      filled: true,
                      fillColor: const Color(0xFF07080B),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (isGmail)
                    TextField(
                      controller: _gmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setState(() => hataMesaji = null),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: tr ? 'Gmail Adresiniz' : 'Gmail salgyňyz',
                        hintText: 'ornek@gmail.com',
                        prefixIcon: const Icon(Icons.mail_outline,
                            color: Color(0xFF4ADE80)),
                        filled: true,
                        fillColor: const Color(0xFF07080B),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                  else
                    TextField(
                      controller: _telefonCtrl,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => setState(() => hataMesaji = null),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText:
                            tr ? 'Telefon Numaranız' : 'Telefon belgiňiz',
                        hintText: '05xx xxx xx xx veya +993...',
                        prefixIcon: const Icon(Icons.phone_android,
                            color: Color(0xFF4ADE80)),
                        filled: true,
                        fillColor: const Color(0xFF07080B),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  if (hataMesaji != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      hataMesaji!,
                      style: const TextStyle(
                        color: Color(0xFFF87171),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _girisYap,
                    icon: const Icon(Icons.login, size: 19),
                    label: Text(
                      isGmail
                          ? (tr ? 'Gmail ile Giriş Yap' : 'Gmail bilen gir')
                          : (tr ? 'Telefon ile Giriş Yap' : 'Telefon bilen gir'),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AnaEkran extends StatefulWidget {
  final String musteriAdi;
  final String musteriGmail;
  final String musteriTelefon;
  final String girisYontemi;
  final String baslangicDili;

  const AnaEkran({
    super.key,
    this.musteriAdi = 'User',
    this.musteriGmail = 'musteri@gmail.com',
    this.musteriTelefon = '+905414509294',
    this.girisYontemi = 'gmail',
    this.baslangicDili = 'Türkçe',
  });

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  late String currentUserName;
  late String currentUserGmail;
  late String currentUserPhone;

  String bankName = 'Garanti';
  String accountHolder = 'UMYTJAN BALTAYEV';
  String ibanAccount = 'TR06 0006 2000 0050 0006 8977 73';
  String whatsappNumber = '05414509294';
  String remoteOnayKodu = kVarsayilanOnayKodu;
  bool odemeZorunlu = true;
  bool onayZorunlu = true;
  String activeAlertNotice =
      'Üns beriň: Töleg geçireniňizde IBAN hasabyna ugradan çek/dekuwuny ibermegi ýatdan çykarmaň.';
  bool showAlertBanner = true;

  late String selectedLanguage;
  bool darkModeEnabled = true;
  bool soundEnabled = true;
  String selectedTone = 'Varsayılan';

  double manatTlKuru = 4.0;
  bool appActive = true;

  final List<BildirimKaydi> _bildirimler = [];

  int get completedCount =>
      _bildirimler.where((k) => k.durum == 'Tamamlandı').length;

  int get pendingCount =>
      _bildirimler.where((k) => k.durum == 'Beklemede').length;

  int get rejectedCount =>
      _bildirimler.where((k) => k.durum == 'Reddedildi').length;

  int get unreadNotificationsCount =>
      _bildirimler.where((k) => !k.okundu).length;

  String seciliHizmet = 'TM CELL';
  String seciliAltBaslik = 'Altyn Asyr';
  final TextEditingController _tutarCtrl = TextEditingController();
  final TextEditingController _notCtrl = TextEditingController();
  bool _odemeYapildiOnayi = false;
  bool _suratIberilsin = false;

  @override
  void initState() {
    super.initState();
    currentUserName = widget.musteriAdi;
    currentUserGmail = widget.musteriGmail;
    currentUserPhone = widget.musteriTelefon;
    selectedLanguage = widget.baslangicDili;
    _yukleUzakAyarlar();
  }

  @override
  void dispose() {
    _tutarCtrl.dispose();
    _notCtrl.dispose();
    super.dispose();
  }

  void _kayitEkle(BildirimKaydi yeniKayit) {
    if (!mounted) return;
    setState(() {
      _bildirimler.insert(0, yeniKayit);
    });
  }

  Future<void> _bildirimlerSayfasiniAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    setState(() {
      for (final k in _bildirimler) {
        k.okundu = true;
      }
    });
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BildirimlerSayfasi(
          userName: currentUserName,
          userPhone: currentUserPhone,
          kayitlar: _bildirimler,
          onayKodu: remoteOnayKodu,
          onayZorunlu: onayZorunlu,
          lang: selectedLanguage,
          soundEnabled: soundEnabled,
          toneStyle: selectedTone,
          onDurumDegistir: (id, yeniDurum) {
            setState(() {
              for (final k in _bildirimler) {
                if (k.id == id) {
                  k.durum = yeniDurum;
                  break;
                }
              }
            });
          },
          onKayitSil: (id) {
            setState(() {
              _bildirimler.removeWhere((k) => k.id == id);
            });
          },
          onTumunuOkunduYap: () {
            setState(() {
              for (final k in _bildirimler) {
                k.okundu = true;
              }
            });
          },
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _yukleUzakAyarlar() async {
    final cfg = await RemoteConfigService.fetchConfig();
    if (!mounted) return;

    setState(() {
      if (cfg['aktif'] is bool) {
        appActive = cfg['aktif'] as bool;
      }

      if (cfg['odeme_zorunlu'] is bool) {
        odemeZorunlu = cfg['odeme_zorunlu'] as bool;
      }

      if (cfg['onay_zorunlu'] is bool) {
        onayZorunlu = cfg['onay_zorunlu'] as bool;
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

      final yeniOnayKodu = cfg['onay_kodu']?.toString().trim();
      if (yeniOnayKodu != null && yeniOnayKodu.isNotEmpty) {
        remoteOnayKodu = yeniOnayKodu;
      } else {
        remoteOnayKodu = kVarsayilanOnayKodu;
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

  Future<void> _tmcellOdemesiAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => TmcellOdemesiSayfasi(
          manatTlKuru: manatTlKuru,
          whatsappNumber: whatsappNumber,
          odemeZorunlu: odemeZorunlu,
          soundEnabled: soundEnabled,
          toneStyle: selectedTone,
          bankName: bankName,
          accountHolder: accountHolder,
          ibanAccount: ibanAccount,
          lang: selectedLanguage,
          onKayitOlustur: _kayitEkle,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _internetPaketleriAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => InternetPaketleriSayfasi(
          whatsappNumber: whatsappNumber,
          odemeZorunlu: odemeZorunlu,
          soundEnabled: soundEnabled,
          toneStyle: selectedTone,
          bankName: bankName,
          accountHolder: accountHolder,
          ibanAccount: ibanAccount,
          lang: selectedLanguage,
          onKayitOlustur: _kayitEkle,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _wifiOdemesiAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => WiFiOdemesiSayfasi(
          whatsappNumber: whatsappNumber,
          odemeZorunlu: odemeZorunlu,
          soundEnabled: soundEnabled,
          toneStyle: selectedTone,
          bankName: bankName,
          accountHolder: accountHolder,
          ibanAccount: ibanAccount,
          lang: selectedLanguage,
          onKayitOlustur: _kayitEkle,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _terminalOdemesiAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => TerminalOdemesiSayfasi(
          whatsappNumber: whatsappNumber,
          odemeZorunlu: odemeZorunlu,
          soundEnabled: soundEnabled,
          toneStyle: selectedTone,
          bankName: bankName,
          accountHolder: accountHolder,
          ibanAccount: ibanAccount,
          lang: selectedLanguage,
          onKayitOlustur: _kayitEkle,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _beletFilmOdemesiAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BeletFilmOdemesiSayfasi(
          whatsappNumber: whatsappNumber,
          odemeZorunlu: odemeZorunlu,
          soundEnabled: soundEnabled,
          toneStyle: selectedTone,
          bankName: bankName,
          accountHolder: accountHolder,
          ibanAccount: ibanAccount,
          lang: selectedLanguage,
          onKayitOlustur: _kayitEkle,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _alemTvOdemesiAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => AlemTvOdemesiSayfasi(
          whatsappNumber: whatsappNumber,
          odemeZorunlu: odemeZorunlu,
          soundEnabled: soundEnabled,
          toneStyle: selectedTone,
          bankName: bankName,
          accountHolder: accountHolder,
          ibanAccount: ibanAccount,
          lang: selectedLanguage,
          onKayitOlustur: _kayitEkle,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _profilEkraniniAc() async {
    playTone(enabled: soundEnabled, toneStyle: selectedTone, isSuccess: false);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfilAyarlarSayfasi(
          userName: currentUserName,
          userGmail: currentUserGmail,
          userPhone: currentUserPhone,
          initialLang: selectedLanguage,
          initialDarkMode: darkModeEnabled,
          initialSound: soundEnabled,
          initialTone: selectedTone,
          bankName: bankName,
          accountHolder: accountHolder,
          ibanAccount: ibanAccount,
          whatsappNumber: whatsappNumber,
          onSave: ({
            required String lang,
            required bool darkMode,
            required bool sound,
            required String tone,
          }) {
            setState(() {
              selectedLanguage = lang;
              darkModeEnabled = darkMode;
              soundEnabled = sound;
              selectedTone = tone;
            });
          },
          onLogout: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const GirisEkrani()),
              (route) => false,
            );
          },
        ),
      ),
    );
  }

  Color get _bgColor =>
      darkModeEnabled ? const Color(0xFF07080A) : const Color(0xFF101318);

  Color get _cardColor =>
      darkModeEnabled ? const Color(0xFF101216) : const Color(0xFF191E26);

  Color get _borderColor =>
      darkModeEnabled ? const Color(0xFF1E222B) : const Color(0xFF2B3340);

  Widget _bildirimAppBarButonu(bool tr) {
    final int okunmamis = unreadNotificationsCount;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: _bildirimlerSayfasiniAc,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: okunmamis > 0 ? const Color(0xFF22C55E) : _borderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              okunmamis > 0
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_none,
              size: 18,
              color: okunmamis > 0
                  ? const Color(0xFF4ADE80)
                  : const Color(0xFFD1D5DB),
            ),
            if (okunmamis > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$okunmamis',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _hizmetKarti({
    required String title,
    required String subtitle,
    required IconData icon,
    VoidCallback? onCustomTap,
  }) {
    final bool selected = seciliHizmet == title;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onCustomTap ??
          () {
            playTone(
              enabled: soundEnabled,
              toneStyle: selectedTone,
              isSuccess: false,
            );
            setState(() {
              seciliHizmet = title;
              seciliAltBaslik = subtitle;
            });
          },
      child: Container(
        height: 102,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: selected
                ? const [Color(0xFF1C2028), Color(0xFF0D0F13)]
                : [_cardColor, _bgColor],
          ),
          border: Border.all(
            color: selected ? const Color(0xFF525A6B) : _borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _bgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _borderColor),
              ),
              child: Icon(icon, size: 20, color: const Color(0xFFE5E7EB)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _durumKutusu({
    required String label,
    required int count,
    required Color accent,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: _bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _borderColor),
          ),
          child: Column(
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(height: 6),
              Text(
                '$count',
                style: TextStyle(
                  color: accent,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartRozeti(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _borderColor),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFE5E7EB),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = selectedLanguage == 'Türkçe';
    final double manatTutar =
        double.tryParse(_tutarCtrl.text.replaceAll(',', '.')) ?? 0;
    final bool odemeOnayiGecerli = !odemeZorunlu || _odemeYapildiOnayi;
    final bool hizliFormHazir = manatTutar > 0 && odemeOnayiGecerli;
    final double tlTutar = seciliHizmet == 'Bölet'
        ? hesaplaBeletFilmToTl(manatTutar)
        : seciliHizmet == 'Alem TV'
            ? hesaplaAlemTvToTl(manatTutar)
            : seciliHizmet == 'Terminal'
                ? hesaplaTerminalToTl(manatTutar)
                : seciliHizmet == 'Wi Fi'
                    ? hesaplaWiFiToTl(manatTutar)
                    : hesaplaManatToTl(manatTutar, varsayilanKur: manatTlKuru);

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: _borderColor),
              ),
              child: const Center(
                child: Text(
                  'AT',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Ali töleg',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
          ],
        ),
        actions: [
          _bildirimAppBarButonu(tr),
          TextButton(
            onPressed: () {
              setState(() {
                selectedLanguage = tr ? 'Türkmençe' : 'Türkçe';
              });
              playTone(
                enabled: soundEnabled,
                toneStyle: selectedTone,
                isSuccess: false,
              );
            },
            child: Text(
              tr ? 'TR | TM' : 'TM | TR',
              style: const TextStyle(
                color: Color(0xFF4ADE80),
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFFD1D5DB)),
            onPressed: _yukleUzakAyarlar,
            tooltip: tr ? 'Yenile' : 'Täzele',
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Color(0xFFD1D5DB)),
            onPressed: _profilEkraniniAc,
            tooltip: 'Profil',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(
            tr
                ? 'Hoş Geldiniz, $currentUserName!'
                : 'Hoş geldiňiz, $currentUserName!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr
                ? 'Ödeme sonrası WhatsApp Business onayınızla işlem aktifleşir'
                : 'Tölegden soň WhatsApp Business tassygyňyz bilen amal işjeňleşýär',
            style: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          if (!appActive)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A0D0F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF5C1D24)),
              ),
              child: Text(
                tr
                    ? 'Hizmet geçici olarak durduruldu.'
                    : 'Hyzmat wagtlaýynça saklanyldy.',
                style: const TextStyle(
                  color: Color(0xFFF87171),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (showAlertBanner && activeAlertNotice.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borderColor),
              ),
              child: Text(
                activeAlertNotice,
                style: const TextStyle(color: Color(0xFFE5E7EB), fontSize: 13),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _hizmetKarti(
                  title: 'TM CELL',
                  subtitle: 'Altyn Asyr',
                  icon: Icons.cell_tower,
                  onCustomTap: _tmcellOdemesiAc,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _hizmetKarti(
                  title: 'İnternet GB',
                  subtitle: tr
                      ? '50 MB – 20 GB paketler'
                      : '50 MB – 20 GB bukjalar',
                  icon: Icons.layers_outlined,
                  onCustomTap: _internetPaketleriAc,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _hizmetKarti(
                  title: 'Wi Fi',
                  subtitle: tr
                      ? '50–250 TMT • Bölge kodları'
                      : '50–250 TMT • Sebit kodlary',
                  icon: Icons.wifi,
                  onCustomTap: _wifiOdemesiAc,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _hizmetKarti(
                  title: 'Terminal',
                  subtitle: '100 Manat = 340 ₺',
                  icon: Icons.point_of_sale,
                  onCustomTap: _terminalOdemesiAc,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _hizmetKarti(
                  title: 'Bölet',
                  subtitle: 'Belet Film / Dijital',
                  icon: Icons.play_circle_outline,
                  onCustomTap: _beletFilmOdemesiAc,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _hizmetKarti(
                  title: 'Alem TV',
                  subtitle: '50 Manat = 210 ₺',
                  icon: Icons.tv,
                  onCustomTap: _alemTvOdemesiAc,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _cardColor,
                    foregroundColor: Colors.white,
                    side: BorderSide(color: _borderColor),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _tmcellOdemesiAc,
                  icon: const Icon(Icons.phone_android, size: 19),
                  label: Text(
                    tr ? 'TMCELL ÖDEME' : 'TMCELL TÖLEG',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF14221A),
                    foregroundColor: const Color(0xFF4ADE80),
                    side: const BorderSide(color: Color(0xFF22C55E)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _bildirimlerSayfasiniAc,
                  icon: const Icon(Icons.notifications_none, size: 19),
                  label: Text(
                    unreadNotificationsCount > 0
                        ? '${tr ? "BİLDİRİMLER" : "HABARLAR"} ($unreadNotificationsCount)'
                        : (tr ? 'BİLDİRİMLER' : 'HABARLAR'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${tr ? "Seçili Hizmet" : "Saýlanan hyzmat"}: $seciliHizmet ($seciliAltBaslik)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$bankName ($accountHolder)',
                  style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  'IBAN: $ibanAccount',
                  style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _tutarCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: tr ? 'Tutar (Manat)' : 'Mukdar (Manat)',
                    helperText:
                        '${tr ? "Ödenecek Tutar" : "Tölenjek mukdar"}: ${formatTl(tlTutar)}',
                    filled: true,
                    fillColor: _bgColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: tr ? 'Numara / Not' : 'Belgi / Telefon',
                    filled: true,
                    fillColor: _bgColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                CheckboxListTile(
                  value: _odemeYapildiOnayi,
                  onChanged: (v) =>
                      setState(() => _odemeYapildiOnayi = v ?? false),
                  title: Text(
                    tr
                        ? 'IBAN hesabına ödemeyi yaptım ve dekontu WhatsApp Business\'a göndereceğim'
                        : 'IBAN hasabyna tölegi geçirdim we çeki WhatsApp Business-e ibererin',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF4ADE80),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  value: _suratIberilsin,
                  onChanged: (v) => setState(() => _suratIberilsin = v ?? false),
                  title: Text(
                    tr
                        ? 'Surat iberilsin (İşlem bitince görsel gönder)'
                        : 'Surat iberilsin (Amal gutaransoň surat ugrat)',
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFFD1D5DB)),
                  ),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hizliFormHazir
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF1A1E26),
                    foregroundColor:
                        hizliFormHazir ? Colors.white : const Color(0xFF6B7280),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.lock_outline, size: 18),
                  label: Text(
                    tr
                        ? 'Ödeme Onayı İçin WhatsApp\'a Gönder'
                        : 'Töleg tassygy üçin WhatsApp-a ugrat',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: hizliFormHazir
                      ? () {
                          playTone(
                            enabled: soundEnabled,
                            toneStyle: selectedTone,
                            isSuccess: true,
                          );
                          final String hamManat = _tutarCtrl.text.trim();
                          final String manatEtiketi =
                              hamManat.isEmpty ? '-' : '$hamManat manat';
                          final String tlEtiketi = formatTl(tlTutar);
                          wpBildirimGonder(
                            context: context,
                            islem: '$seciliHizmet ($seciliAltBaslik)',
                            tutar: '$hamManat TMT ($tlEtiketi)',
                            not: _notCtrl.text.trim(),
                            odemeYapildi: odemeOnayiGecerli,
                            gecseSuratIberilsin: _suratIberilsin,
                            telefon: whatsappNumber,
                            soundEnabled: soundEnabled,
                            toneStyle: selectedTone,
                            lang: selectedLanguage,
                            musteriTelefonu: _notCtrl.text.trim().isEmpty
                                ? currentUserPhone
                                : _notCtrl.text.trim(),
                            miktarManat: manatEtiketi,
                            tutarTl: tlEtiketi,
                            onKayitOlustur: _kayitEkle,
                          );
                        }
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.receipt_long,
                            size: 17, color: Color(0xFF9CA3AF)),
                        const SizedBox(width: 8),
                        Text(
                          tr ? 'İşlemlerim' : 'Amallarym',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: _bildirimlerSayfasiniAc,
                      child: Text(
                        tr ? 'Tümünü Gör' : 'Ählisini gör',
                        style: const TextStyle(
                          color: Color(0xFF4ADE80),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _durumKutusu(
                      label: tr ? 'Tamamlandı' : 'Tamamlandy',
                      count: completedCount,
                      accent: const Color(0xFF4ADE80),
                      icon: Icons.check_circle_outline,
                      onTap: _bildirimlerSayfasiniAc,
                    ),
                    const SizedBox(width: 8),
                    _durumKutusu(
                      label: tr ? 'Beklemede' : 'Garaşylýar',
                      count: pendingCount,
                      accent: const Color(0xFFFBBF24),
                      icon: Icons.hourglass_bottom,
                      onTap: _bildirimlerSayfasiniAc,
                    ),
                    const SizedBox(width: 8),
                    _durumKutusu(
                      label: tr ? 'Reddedildi' : 'Ret edildi',
                      count: rejectedCount,
                      accent: const Color(0xFFF87171),
                      icon: Icons.cancel_outlined,
                      onTap: _bildirimlerSayfasiniAc,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.headset_mic_outlined,
                        size: 17, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 8),
                    Text(
                      tr ? 'Bizimle iletişime geçin' : 'Biz bilen habarlaşyň',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: _bgColor,
                          foregroundColor: Colors.white,
                          side: BorderSide(color: _borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => wpBildirimGonder(
                          context: context,
                          islem: '$seciliHizmet (Destek)',
                          tutar: '-',
                          not: tr ? 'Destek talebi' : 'Goldaw haýyşy',
                          odemeYapildi: true,
                          telefon: whatsappNumber,
                          soundEnabled: soundEnabled,
                          toneStyle: selectedTone,
                          lang: selectedLanguage,
                        ),
                        icon: const Icon(Icons.chat_bubble_outline, size: 17),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: _bgColor,
                          foregroundColor: Colors.white,
                          side: BorderSide(color: _borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _profilEkraniniAc,
                        icon: const Icon(Icons.person_outline, size: 17),
                        label: const Text('Profil'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 14, color: Color(0xFF6B7280)),
              const SizedBox(width: 6),
              Text(
                tr
                    ? 'Ödeme onayı olmadan işlem tamamlanmaz'
                    : 'Töleg tassyklanman amal tamamlanmaýar',
                style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _kartRozeti('VISA'),
              _kartRozeti('Mastercard'),
              _kartRozeti('AMEX'),
              _kartRozeti('DISCOVER'),
              _kartRozeti('DINERS'),
              _kartRozeti('JCB'),
            ],
          ),
        ],
      ),
    );
  }
}

class BildirimlerSayfasi extends StatefulWidget {
  final String userName;
  final String userPhone;
  final List<BildirimKaydi> kayitlar;
  final String onayKodu;
  final bool onayZorunlu;
  final String lang;
  final bool soundEnabled;
  final String toneStyle;
  final void Function(String id, String yeniDurum) onDurumDegistir;
  final void Function(String id) onKayitSil;
  final VoidCallback onTumunuOkunduYap;

  const BildirimlerSayfasi({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.kayitlar,
    this.onayKodu = kVarsayilanOnayKodu,
    this.onayZorunlu = true,
    this.lang = 'Türkçe',
    this.soundEnabled = true,
    this.toneStyle = 'Varsayılan',
    required this.onDurumDegistir,
    required this.onKayitSil,
    required this.onTumunuOkunduYap,
  });

  @override
  State<BildirimlerSayfasi> createState() => _BildirimlerSayfasiState();
}

class _BildirimlerSayfasiState extends State<BildirimlerSayfasi> {
  String _filtreDurum = 'Tümü';

  Color _durumRengi(String durum) {
    switch (durum) {
      case 'Tamamlandı':
        return const Color(0xFF22C55E);
      case 'Reddedildi':
        return const Color(0xFFEF4444);
      case 'Beklemede':
      default:
        return const Color(0xFFF59E0B);
    }
  }

  String _durumEtiketi(String durum, bool tr) {
    if (tr) {
      return durum == 'Beklemede' ? 'Ödeme Onayı Bekleniyor' : durum;
    }
    switch (durum) {
      case 'Tamamlandı':
        return 'Tamamlandy';
      case 'Reddedildi':
        return 'Ret edildi';
      case 'Beklemede':
      default:
        return 'Töleg tassygyna garaşylýar';
    }
  }

  String _altDurumMetni(String durum, bool tr) {
    switch (durum) {
      case 'Tamamlandı':
        return tr
            ? 'Ödeme onaylandı ve işlem tamamlandı'
            : 'Töleg tassyklanyldy we amal tamamlandy';
      case 'Reddedildi':
        return tr ? 'Ödeme/işlem reddedildi' : 'Töleg/amal ret edildi';
      case 'Beklemede':
      default:
        return tr
            ? 'Ödeme yapılmadan/onaylanmadan işlem yapılmaz'
            : 'Töleg geçirilmän we tassyklanman amal edilmeýär';
    }
  }

  Future<bool> _yoneticiOnayKoduDogrula({
    required String islemAdi,
    required String hedefDurum,
  }) async {
    if (!widget.onayZorunlu) return true;

    final bool tr = widget.lang == 'Türkçe';
    final TextEditingController kodCtrl = TextEditingController();
    String? hata;

    final bool? gecerli = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF141820),
              title: Text(
                tr ? 'Yönetici Onayı Gerekli' : 'Ýolbaşçy tassygy gerek',
                style: const TextStyle(color: Colors.white, fontSize: 17),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr
                        ? '$islemAdi kaydını "$hedefDurum" yapmak için onay kodunu girin:'
                        : '$islemAdi ýazgysyny "$hedefDurum" etmek üçin tassyklama koduny giriziň:',
                    style: const TextStyle(
                      color: Color(0xFFD1D5DB),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: kodCtrl,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: tr ? 'Onay Kodu' : 'Tassyklama kody',
                      filled: true,
                      fillColor: const Color(0xFF0A0C10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  if (hata != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      hata!,
                      style: const TextStyle(
                        color: Color(0xFFF87171),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(tr ? 'İptal' : 'Goýbolsun'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (kodCtrl.text.trim() == widget.onayKodu.trim()) {
                      Navigator.pop(ctx, true);
                    } else {
                      setDialogState(() {
                        hata = tr
                            ? 'Onay kodu hatalı. Yetkisiz işlem engellendi.'
                            : 'Tassyklama kody nädogry. Rugsatsyz amal bes edildi.';
                      });
                    }
                  },
                  child: Text(tr ? 'Doğrula' : 'Tassykla'),
                ),
              ],
            );
          },
        );
      },
    );

    kodCtrl.dispose();
    return gecerli == true;
  }

  Future<void> _durumGuncelleGuvenli(
      BildirimKaydi kayit, String yeniDurum) async {
    final bool onaylandi = await _yoneticiOnayKoduDogrula(
      islemAdi: kayit.baslik,
      hedefDurum: yeniDurum,
    );
    if (!onaylandi || !mounted) return;

    playTone(
      enabled: widget.soundEnabled,
      toneStyle: widget.toneStyle,
      isSuccess: yeniDurum == 'Tamamlandı',
    );
    widget.onDurumDegistir(kayit.id, yeniDurum);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = widget.lang == 'Türkçe';
    final List<BildirimKaydi> filtrelenen = _filtreDurum == 'Tümü'
        ? widget.kayitlar
        : widget.kayitlar.where((k) => k.durum == _filtreDurum).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07080A),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr ? 'Bildirimler / İşlemlerim' : 'Habarlar / Amallarym',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: tr ? 'Tümünü okundu yap' : 'Ählisini okalan et',
            icon: const Icon(Icons.done_all, color: Color(0xFF38BDF8)),
            onPressed: () {
              widget.onTumunuOkunduYap();
              playTone(
                enabled: widget.soundEnabled,
                toneStyle: widget.toneStyle,
                isSuccess: false,
              );
              setState(() {});
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF121418),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF232833)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 18, color: Color(0xFF9CA3AF)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr ? 'Ad Soyad' : 'Ady Familiýasy',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              widget.userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Row(
                  children: [
                    const Icon(Icons.phone_outlined,
                        size: 17, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          tr ? 'Telefon Numarası' : 'Telefon belgisi',
                          style: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          widget.userPhone,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                'Tümü',
                'Tamamlandı',
                'Beklemede',
                'Reddedildi',
              ].map((filtre) {
                final bool secili = _filtreDurum == filtre;
                final String etiket = filtre == 'Tümü'
                    ? (tr
                        ? 'Tümü (${widget.kayitlar.length})'
                        : 'Ählisi (${widget.kayitlar.length})')
                    : _durumEtiketi(filtre, tr);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _filtreDurum = filtre),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: secili
                            ? const Color(0xFF16A34A)
                            : const Color(0xFF101216),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: secili
                              ? const Color(0xFF22C55E)
                              : const Color(0xFF232833),
                        ),
                      ),
                      child: Text(
                        etiket,
                        style: TextStyle(
                          color:
                              secili ? Colors.white : const Color(0xFFD1D5DB),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (filtrelenen.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1014),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1E222B)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.notifications_none,
                    size: 38,
                    color: Color(0xFF6B7280),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr
                        ? 'Henüz bildirim veya işlem kaydı yok.'
                        : 'Entek habar ýa-da amal ýazgysy ýok.',
                    style: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr
                        ? 'Müşteri ödeme yapıp WhatsApp Business\'a bildirdiğinde burada görünür.'
                        : 'Müşderi töleg edip WhatsApp Business-e habar berende şu ýerde görünýär.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            )
          else
            ...filtrelenen.map((kayit) {
              final Color accent = _durumRengi(kayit.durum);
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF143520),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.75),
                    width: 1.4,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kayit.baslik,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                kayit.tarihSaat,
                                style: const TextStyle(
                                  color: Color(0xFFD1D5DB),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: accent),
                          ),
                          child: Text(
                            _durumEtiketi(kayit.durum, tr),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(
                      color: Color(0xFF285337),
                      height: 20,
                      thickness: 1,
                    ),
                    Row(
                      children: [
                        const Icon(Icons.phone_outlined,
                            size: 15, color: Color(0xFFD1D5DB)),
                        const SizedBox(width: 7),
                        Text(
                          '${tr ? "Telefon" : "Telefon"}: ${kayit.telefon}',
                          style: const TextStyle(
                            color: Color(0xFFE5E7EB),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.attach_money,
                            size: 15, color: Color(0xFFD1D5DB)),
                        const SizedBox(width: 7),
                        Text(
                          '${tr ? "Miktar" : "Mukdar"}: ${kayit.miktarManat}',
                          style: const TextStyle(
                            color: Color(0xFFE5E7EB),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.currency_lira,
                            size: 15, color: Color(0xFFD1D5DB)),
                        const SizedBox(width: 7),
                        Text(
                          '${tr ? "Tutar (TL)" : "Mukdar (TL)"}: ${kayit.tutarTl}',
                          style: const TextStyle(
                            color: Color(0xFFE5E7EB),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF11151C),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF232A36)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            kayit.durum == 'Tamamlandı'
                                ? Icons.check_circle
                                : Icons.lock_clock,
                            size: 17,
                            color: accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _altDurumMetni(kayit.durum, tr),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kayit.durum == 'Tamamlandı'
                                  ? const Color(0xFF1B4332)
                                  : const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            onPressed: kayit.durum == 'Tamamlandı'
                                ? null
                                : () => _durumGuncelleGuvenli(
                                    kayit, 'Tamamlandı'),
                            icon: const Icon(Icons.verified_user, size: 15),
                            label: Text(
                              kayit.durum == 'Tamamlandı'
                                  ? (tr ? 'Onaylandı' : 'Tassyklanyldy')
                                  : (tr
                                      ? 'Uzaktan Onayla'
                                      : 'Uzakdan tassykla'),
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFFBBF24),
                              side: const BorderSide(color: Color(0xFFF59E0B)),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            onPressed: kayit.durum == 'Beklemede'
                                ? null
                                : () => _durumGuncelleGuvenli(
                                    kayit, 'Beklemede'),
                            child: Text(
                              tr ? 'Beklet' : 'Garaşdyr',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFF87171),
                              side: const BorderSide(color: Color(0xFFEF4444)),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            onPressed: kayit.durum == 'Reddedildi'
                                ? null
                                : () => _durumGuncelleGuvenli(
                                    kayit, 'Reddedildi'),
                            child: Text(
                              tr ? 'Reddet' : 'Ret et',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Color(0xFFD1D5DB), size: 20),
                          onPressed: () {
                            widget.onKayitSil(kayit.id);
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class WiFiOdemesiSayfasi extends StatefulWidget {
  final String whatsappNumber;
  final bool odemeZorunlu;
  final bool soundEnabled;
  final String toneStyle;
  final String bankName;
  final String accountHolder;
  final String ibanAccount;
  final String lang;
  final void Function(BildirimKaydi yeniKayit)? onKayitOlustur;

  const WiFiOdemesiSayfasi({
    super.key,
    required this.whatsappNumber,
    this.odemeZorunlu = true,
    required this.soundEnabled,
    required this.toneStyle,
    required this.bankName,
    required this.accountHolder,
    required this.ibanAccount,
    this.lang = 'Türkçe',
    this.onKayitOlustur,
  });

  @override
  State<WiFiOdemesiSayfasi> createState() => _WiFiOdemesiSayfasiState();
}

class _WiFiOdemesiSayfasiState extends State<WiFiOdemesiSayfasi> {
  final TextEditingController _aboneNoCtrl = TextEditingController();
  final TextEditingController _tutarCtrl = TextEditingController(text: '50');
  int _seciliBolgeIndex = 0;
  bool _odemeTamamlandiOnayi = false;

  static const List> _bolgeKodlari = [
    {'kod': '12', 'bolgeTr': 'Aşgabat', 'bolgeTm': 'Aşgabat'},
    {'kod': '13', 'bolgeTr': 'Ahal', 'bolgeTm': 'Ahal'},
    {'kod': '24', 'bolgeTr': 'Balkan', 'bolgeTm': 'Balkan'},
    {'kod': '32', 'bolgeTr': 'Daşoguz', 'bolgeTm': 'Daşoguz'},
    {'kod': '42', 'bolgeTr': 'Lebap', 'bolgeTm': 'Lebap'},
    {'kod': '52', 'bolgeTr': 'Mary', 'bolgeTm': 'Mary'},
  ];

  static const List> _wifiTarifeleri = [
    {'manat': 50, 'tl': 170},
    {'manat': 100, 'tl': 340},
    {'manat': 150, 'tl': 500},
    {'manat': 200, 'tl': 660},
    {'manat': 250, 'tl': 830},
  ];

  @override
  void dispose() {
    _aboneNoCtrl.dispose();
    _tutarCtrl.dispose();
    super.dispose();
  }

  Future<void> _kopyala(String etiket, String deger) async {
    final bool tr = widget.lang == 'Türkçe';
    await Clipboard.setData(ClipboardData(text: deger));
    playTone(
      enabled: widget.soundEnabled,
      toneStyle: widget.toneStyle,
      isSuccess: false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr ? '$etiket kopyalandı' : '$etiket göçürildi'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _adimRozeti(String numara) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: Color(0xFF141820),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          numara,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _bilgiSatiri({
    required String baslik,
    required String deger,
    required IconData ikon,
    required VoidCallback onCopy,
    bool monospace = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF07080B),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF1E232D)),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 19, color: const Color(0xFF9CA3AF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  deger,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: monospace ? 13 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: monospace ? 0.5 : 0.1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: Color(0xFFE5E7EB),
            ),
            tooltip: baslik,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = widget.lang == 'Türkçe';
    final String bankaAdi =
        widget.bankName.trim().isEmpty ? 'Garanti' : widget.bankName.trim();
    final String hesapSahibi = widget.accountHolder.trim().isEmpty
        ? 'UMYTJAN BALTAYEV'
        : widget.accountHolder.trim();
    final String ibanNo = widget.ibanAccount.trim().isEmpty
        ? 'TR06 0006 2000 0050 0006 8977 73'
        : widget.ibanAccount.trim();

    final Map<String, String> seciliBolge = _bolgeKodlari[_seciliBolgeIndex];
    final String bolgeKodu = seciliBolge['kod']!;
    final String bolgeAdi =
        (tr ? seciliBolge['bolgeTr'] : seciliBolge['bolgeTm'])!;

    final String temizNo = _aboneNoCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final String rawTutar = _tutarCtrl.text.trim().replaceAll(',', '.');
    final double manat = double.tryParse(rawTutar) ?? 0;
    final bool tutarGecerli = manat > 0;
    final bool odemeOnayiGecerli = !widget.odemeZorunlu || _odemeTamamlandiOnayi;
    final bool formHazir = temizNo.isNotEmpty && tutarGecerli && odemeOnayiGecerli;
    final double tlTutar = hesaplaWiFiToTl(manat);

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07080A),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr ? 'Wi-Fi Ödemesi' : 'Wi-Fi Tölegi',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                Row(
                  children: [
                    _adimRozeti('1'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '1. Bölge Kodu, Numara ve Tutar'
                          : '1. Sebit kody, belgi we mukdar',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr ? 'Bölge Kodu Seçin' : 'Sebit koduny saýlaň',
                        style: const TextStyle(
                          color: Color(0xFFD1D5DB),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(_bolgeKodlari.length, (index) {
                          final item = _bolgeKodlari[index];
                          final String kod = item['kod']!;
                          final String ad =
                              (tr ? item['bolgeTr'] : item['bolgeTm'])!;
                          final bool secili = _seciliBolgeIndex == index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              playTone(
                                enabled: widget.soundEnabled,
                                toneStyle: widget.toneStyle,
                                isSuccess: false,
                              );
                              setState(() {
                                _seciliBolgeIndex = index;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF07080B),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: secili
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF232833),
                                ),
                              ),
                              child: Text(
                                '$ad ($kod)',
                                style: TextStyle(
                                  color: secili
                                      ? Colors.white
                                      : const Color(0xFFD1D5DB),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _aboneNoCtrl,
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr
                              ? 'Wi-Fi / Ev Telefon Numarası'
                              : 'Wi-Fi / Öý telefon belgisi',
                          labelStyle: const TextStyle(color: Color(0xFFD1D5DB)),
                          hintText: 'xx xx xx',
                          prefixText: '+993 ($bolgeKodu) ',
                          prefixStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF282E3A),
                              width: 1.3,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr
                            ? 'Wi-Fi Tarifeleri (Manuel tutar da girebilirsiniz)'
                            : 'Wi-Fi nyrhlary (Islendik mukdar ýazyp bilersiňiz)',
                        style: const TextStyle(
                          color: Color(0xFFD1D5DB),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        itemCount: _wifiTarifeleri.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 2.45,
                        ),
                        itemBuilder: (context, index) {
                          final pkg = _wifiTarifeleri[index];
                          final int m = pkg['manat']!;
                          final int tl = pkg['tl']!;
                          final bool secili = manat == m.toDouble();

                          return InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: () {
                              playTone(
                                enabled: widget.soundEnabled,
                                toneStyle: widget.toneStyle,
                                isSuccess: false,
                              );
                              setState(() {
                                _tutarCtrl.text = '$m';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? const Color(0xFF143522)
                                    : const Color(0xFF07080B),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: secili
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF232833),
                                  width: secili ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$m Manat',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '= $tl ₺',
                                    style: const TextStyle(
                                      color: Color(0xFF4ADE80),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tutarCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr ? 'Tutar (Manat)' : 'Mukdar (Manat)',
                          hintText: '50, 100, 150, 200, 250...',
                          hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF1F242E)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF07080B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF1F242E)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr ? 'Wi-Fi TL Tutarı:' : 'Wi-Fi TL mukdary:',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              formatTl(tlTutar),
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _adimRozeti('2'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '2. Banka ve IBAN Bilgileri'
                          : '2. Bank we IBAN maglumatlary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _bilgiSatiri(
                        baslik: tr ? 'Banka Adı' : 'Bankyň ady',
                        deger: bankaAdi,
                        ikon: Icons.account_balance_outlined,
                        onCopy: () => _kopyala(
                            tr ? 'Banka adı' : 'Bankyň ady', bankaAdi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'Ad Soyad' : 'Ady Familiýasy',
                        deger: hesapSahibi,
                        ikon: Icons.person_outline,
                        onCopy: () => _kopyala(
                            tr ? 'Ad Soyad' : 'Ady Familiýasy', hesapSahibi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'IBAN Numarası' : 'IBAN belgisi',
                        deger: ibanNo,
                        ikon: Icons.credit_card_outlined,
                        monospace: true,
                        onCopy: () => _kopyala(
                            tr ? 'IBAN numarası' : 'IBAN belgisi', ibanNo),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF141820),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF2D3340)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () {
                          final String hepsi = tr
                              ? 'Banka: $bankaAdi\nAd Soyad: $hesapSahibi\nIBAN: $ibanNo'
                              : 'Bank: $bankaAdi\nAdy Familiýasy: $hesapSahibi\nIBAN: $ibanNo';
                          _kopyala(
                              tr
                                  ? 'Tüm IBAN bilgileri'
                                  : 'Ähli IBAN maglumatlary',
                              hepsi);
                        },
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: Text(
                          tr
                              ? 'Tüm Bilgileri Kopyala'
                              : 'Ähli maglumatlary göçür',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _odemeTamamlandiOnayi,
                        onChanged: (v) =>
                            setState(() => _odemeTamamlandiOnayi = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          tr
                              ? 'Ödemeyi IBAN\'a yaptım (Onayınız olmadan işlem tamamlanmaz)'
                              : 'Tölegi IBAN-a geçirdim (Tassygyňyz bolmasa amal tamamlanmaz)',
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: const BoxDecoration(
              color: Color(0xFF07080A),
              border: Border(top: BorderSide(color: Color(0xFF181C24))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: formHazir
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF15181E),
                  foregroundColor:
                      formHazir ? Colors.white : const Color(0xFF6B7280),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: formHazir
                    ? () async {
                        playTone(
                          enabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          isSuccess: true,
                        );
                        final String manatStr = manat % 1 == 0
                            ? manat.toInt().toString()
                            : manat.toStringAsFixed(2);
                        final String tamNo = '+993 ($bolgeKodu) $temizNo';
                        await wpBildirimGonder(
                          context: context,
                          islem: 'Wi-Fi - $bolgeAdi ($tamNo)',
                          tutar: '$manatStr TMT (${formatTl(tlTutar)})',
                          not:
                              'Wi-Fi ($bolgeAdi / $bolgeKodu) - $bankaAdi / $hesapSahibi - No: $tamNo',
                          odemeYapildi: odemeOnayiGecerli,
                          telefon: widget.whatsappNumber,
                          soundEnabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          lang: widget.lang,
                          musteriTelefonu: tamNo,
                          miktarManat: '$manatStr manat',
                          tutarTl: formatTl(tlTutar),
                          onKayitOlustur: widget.onKayitOlustur,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    : null,
                icon: const Icon(Icons.send, size: 19),
                label: Text(
                  tr
                      ? 'Ödeme Bildirimi Gönder (WhatsApp Business)'
                      : 'Töleg habaryny ugrat (WhatsApp Business)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TerminalOdemesiSayfasi extends StatefulWidget {
  final String whatsappNumber;
  final bool odemeZorunlu;
  final bool soundEnabled;
  final String toneStyle;
  final String bankName;
  final String accountHolder;
  final String ibanAccount;
  final String lang;
  final void Function(BildirimKaydi yeniKayit)? onKayitOlustur;

  const TerminalOdemesiSayfasi({
    super.key,
    required this.whatsappNumber,
    this.odemeZorunlu = true,
    required this.soundEnabled,
    required this.toneStyle,
    required this.bankName,
    required this.accountHolder,
    required this.ibanAccount,
    this.lang = 'Türkçe',
    this.onKayitOlustur,
  });

  @override
  State<TerminalOdemesiSayfasi> createState() => _TerminalOdemesiSayfasiState();
}

class _TerminalOdemesiSayfasiState extends State<TerminalOdemesiSayfasi> {
  final TextEditingController _terminalNoCtrl = TextEditingController();
  final TextEditingController _tutarCtrl = TextEditingController(text: '100');
  bool _odemeTamamlandiOnayi = false;

  static const List<int> _hizliManatlar = [50, 100, 150, 200, 300, 500];

  @override
  void dispose() {
    _terminalNoCtrl.dispose();
    _tutarCtrl.dispose();
    super.dispose();
  }

  Future<void> _kopyala(String etiket, String deger) async {
    final bool tr = widget.lang == 'Türkçe';
    await Clipboard.setData(ClipboardData(text: deger));
    playTone(
      enabled: widget.soundEnabled,
      toneStyle: widget.toneStyle,
      isSuccess: false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr ? '$etiket kopyalandı' : '$etiket göçürildi'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _adimRozeti(String numara) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: Color(0xFF141820),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          numara,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _bilgiSatiri({
    required String baslik,
    required String deger,
    required IconData ikon,
    required VoidCallback onCopy,
    bool monospace = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF07080B),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF1E232D)),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 19, color: const Color(0xFF9CA3AF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  deger,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: monospace ? 13 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: monospace ? 0.5 : 0.1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: Color(0xFFE5E7EB),
            ),
            tooltip: baslik,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = widget.lang == 'Türkçe';
    final String bankaAdi =
        widget.bankName.trim().isEmpty ? 'Garanti' : widget.bankName.trim();
    final String hesapSahibi = widget.accountHolder.trim().isEmpty
        ? 'UMYTJAN BALTAYEV'
        : widget.accountHolder.trim();
    final String ibanNo = widget.ibanAccount.trim().isEmpty
        ? 'TR06 0006 2000 0050 0006 8977 73'
        : widget.ibanAccount.trim();

    final String rawTutar = _tutarCtrl.text.trim().replaceAll(',', '.');
    final double manat = double.tryParse(rawTutar) ?? 0;
    final bool tutarGecerli = manat > 0;
    final String terminalNo = _terminalNoCtrl.text.trim();
    final bool odemeOnayiGecerli = !widget.odemeZorunlu || _odemeTamamlandiOnayi;
    final bool formHazir =
        terminalNo.isNotEmpty && tutarGecerli && odemeOnayiGecerli;
    final double tlTutar = hesaplaTerminalToTl(manat);

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07080A),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr ? 'Terminal Ödemesi' : 'Terminal Tölegi',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                Row(
                  children: [
                    _adimRozeti('1'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '1. Terminal Numarası ve Tutar'
                          : '1. Terminal belgisi we mukdar',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _terminalNoCtrl,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr
                              ? 'Terminal / Hesap Numarası'
                              : 'Terminal / Hasap belgisi',
                          labelStyle: const TextStyle(color: Color(0xFFD1D5DB)),
                          hintText: tr
                              ? 'Terminal no veya +993...'
                              : 'Terminal belgisi ýa-da +993...',
                          hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                          prefixIcon: const Icon(
                            Icons.point_of_sale,
                            color: Color(0xFF9CA3AF),
                            size: 20,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF282E3A),
                              width: 1.3,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr
                            ? 'Tarife: 100 Manat = 340 ₺ (Manuel tutar girebilirsiniz)'
                            : 'Nyrh: 100 Manat = 340 ₺ (Islendik mukdar ýazyp bilersiňiz)',
                        style: const TextStyle(
                          color: Color(0xFFD1D5DB),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _hizliManatlar.map((m) {
                          final bool secili = manat == m.toDouble();
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              playTone(
                                enabled: widget.soundEnabled,
                                toneStyle: widget.toneStyle,
                                isSuccess: false,
                              );
                              setState(() {
                                _tutarCtrl.text = '$m';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF07080B),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: secili
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF232833),
                                ),
                              ),
                              child: Text(
                                '$m TMT = ${formatTl(hesaplaTerminalToTl(m.toDouble()))}',
                                style: TextStyle(
                                  color: secili
                                      ? Colors.white
                                      : const Color(0xFFD1D5DB),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tutarCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr ? 'Tutar (Manat)' : 'Mukdar (Manat)',
                          hintText: '50, 100, 200...',
                          hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF1F242E)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF07080B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF1F242E)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr ? 'Terminal TL Tutarı:' : 'Terminal TL mukdary:',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              formatTl(tlTutar),
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _adimRozeti('2'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '2. Banka ve IBAN Bilgileri'
                          : '2. Bank we IBAN maglumatlary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _bilgiSatiri(
                        baslik: tr ? 'Banka Adı' : 'Bankyň ady',
                        deger: bankaAdi,
                        ikon: Icons.account_balance_outlined,
                        onCopy: () => _kopyala(
                            tr ? 'Banka adı' : 'Bankyň ady', bankaAdi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'Ad Soyad' : 'Ady Familiýasy',
                        deger: hesapSahibi,
                        ikon: Icons.person_outline,
                        onCopy: () => _kopyala(
                            tr ? 'Ad Soyad' : 'Ady Familiýasy', hesapSahibi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'IBAN Numarası' : 'IBAN belgisi',
                        deger: ibanNo,
                        ikon: Icons.credit_card_outlined,
                        monospace: true,
                        onCopy: () => _kopyala(
                            tr ? 'IBAN numarası' : 'IBAN belgisi', ibanNo),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF141820),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF2D3340)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () {
                          final String hepsi = tr
                              ? 'Banka: $bankaAdi\nAd Soyad: $hesapSahibi\nIBAN: $ibanNo'
                              : 'Bank: $bankaAdi\nAdy Familiýasy: $hesapSahibi\nIBAN: $ibanNo';
                          _kopyala(
                              tr
                                  ? 'Tüm IBAN bilgileri'
                                  : 'Ähli IBAN maglumatlary',
                              hepsi);
                        },
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: Text(
                          tr
                              ? 'Tüm Bilgileri Kopyala'
                              : 'Ähli maglumatlary göçür',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _odemeTamamlandiOnayi,
                        onChanged: (v) =>
                            setState(() => _odemeTamamlandiOnayi = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          tr
                              ? 'Ödemeyi IBAN\'a yaptım (Onayınız olmadan işlem tamamlanmaz)'
                              : 'Tölegi IBAN-a geçirdim (Tassygyňyz bolmasa amal tamamlanmaz)',
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: const BoxDecoration(
              color: Color(0xFF07080A),
              border: Border(top: BorderSide(color: Color(0xFF181C24))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: formHazir
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF15181E),
                  foregroundColor:
                      formHazir ? Colors.white : const Color(0xFF6B7280),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: formHazir
                    ? () async {
                        playTone(
                          enabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          isSuccess: true,
                        );
                        final String manatStr = manat % 1 == 0
                            ? manat.toInt().toString()
                            : manat.toStringAsFixed(2);
                        await wpBildirimGonder(
                          context: context,
                          islem: 'Terminal ($terminalNo)',
                          tutar: '$manatStr TMT (${formatTl(tlTutar)})',
                          not:
                              'Terminal - $bankaAdi / $hesapSahibi - No: $terminalNo',
                          odemeYapildi: odemeOnayiGecerli,
                          telefon: widget.whatsappNumber,
                          soundEnabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          lang: widget.lang,
                          musteriTelefonu: terminalNo,
                          miktarManat: '$manatStr manat',
                          tutarTl: formatTl(tlTutar),
                          onKayitOlustur: widget.onKayitOlustur,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    : null,
                icon: const Icon(Icons.send, size: 19),
                label: Text(
                  tr
                      ? 'Ödeme Bildirimi Gönder (WhatsApp Business)'
                      : 'Töleg habaryny ugrat (WhatsApp Business)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AlemTvOdemesiSayfasi extends StatefulWidget {
  final String whatsappNumber;
  final bool odemeZorunlu;
  final bool soundEnabled;
  final String toneStyle;
  final String bankName;
  final String accountHolder;
  final String ibanAccount;
  final String lang;
  final void Function(BildirimKaydi yeniKayit)? onKayitOlustur;

  const AlemTvOdemesiSayfasi({
    super.key,
    required this.whatsappNumber,
    this.odemeZorunlu = true,
    required this.soundEnabled,
    required this.toneStyle,
    required this.bankName,
    required this.accountHolder,
    required this.ibanAccount,
    this.lang = 'Türkçe',
    this.onKayitOlustur,
  });

  @override
  State<AlemTvOdemesiSayfasi> createState() => _AlemTvOdemesiSayfasiState();
}

class _AlemTvOdemesiSayfasiState extends State<AlemTvOdemesiSayfasi> {
  final TextEditingController _kartNoCtrl = TextEditingController();
  final TextEditingController _tutarCtrl = TextEditingController(text: '50');
  bool _odemeTamamlandiOnayi = false;

  static const List<int> _hizliManatlar = [50, 100, 150, 200];

  @override
  void dispose() {
    _kartNoCtrl.dispose();
    _tutarCtrl.dispose();
    super.dispose();
  }

  Future<void> _kopyala(String etiket, String deger) async {
    final bool tr = widget.lang == 'Türkçe';
    await Clipboard.setData(ClipboardData(text: deger));
    playTone(
      enabled: widget.soundEnabled,
      toneStyle: widget.toneStyle,
      isSuccess: false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr ? '$etiket kopyalandı' : '$etiket göçürildi'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _adimRozeti(String numara) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: Color(0xFF141820),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          numara,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _bilgiSatiri({
    required String baslik,
    required String deger,
    required IconData ikon,
    required VoidCallback onCopy,
    bool monospace = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF07080B),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF1E232D)),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 19, color: const Color(0xFF9CA3AF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  deger,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: monospace ? 13 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: monospace ? 0.5 : 0.1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: Color(0xFFE5E7EB),
            ),
            tooltip: baslik,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = widget.lang == 'Türkçe';
    final String bankaAdi =
        widget.bankName.trim().isEmpty ? 'Garanti' : widget.bankName.trim();
    final String hesapSahibi = widget.accountHolder.trim().isEmpty
        ? 'UMYTJAN BALTAYEV'
        : widget.accountHolder.trim();
    final String ibanNo = widget.ibanAccount.trim().isEmpty
        ? 'TR06 0006 2000 0050 0006 8977 73'
        : widget.ibanAccount.trim();

    final String rawTutar = _tutarCtrl.text.trim().replaceAll(',', '.');
    final double manat = double.tryParse(rawTutar) ?? 0;
    final bool tutarGecerli = manat > 0;
    final String aboneNo = _kartNoCtrl.text.trim();
    final bool odemeOnayiGecerli = !widget.odemeZorunlu || _odemeTamamlandiOnayi;
    final bool formHazir =
        aboneNo.isNotEmpty && tutarGecerli && odemeOnayiGecerli;
    final double tlTutar = hesaplaAlemTvToTl(manat);

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07080A),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr ? 'Alem TV Ödemesi' : 'Alem TV Tölegi',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                Row(
                  children: [
                    _adimRozeti('1'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '1. Alem TV Abone ve Tutar'
                          : '1. Alem TV belgi we mukdar',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _kartNoCtrl,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr
                              ? 'Alem TV Kart / Telefon Numarası'
                              : 'Alem TV kart / telefon belgisi',
                          labelStyle: const TextStyle(color: Color(0xFFD1D5DB)),
                          hintText: tr
                              ? 'Kart no veya +993...'
                              : 'Kart belgisi ýa-da +993...',
                          hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                          prefixIcon: const Icon(
                            Icons.tv,
                            color: Color(0xFF9CA3AF),
                            size: 20,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF282E3A),
                              width: 1.3,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr
                            ? 'Tarife: 50 Manat = 210 ₺ (Manuel tutar girebilirsiniz)'
                            : 'Nyrh: 50 Manat = 210 ₺ (Islendik mukdar ýazyp bilersiňiz)',
                        style: const TextStyle(
                          color: Color(0xFFD1D5DB),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _hizliManatlar.map((m) {
                          final bool secili = manat == m.toDouble();
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              playTone(
                                enabled: widget.soundEnabled,
                                toneStyle: widget.toneStyle,
                                isSuccess: false,
                              );
                              setState(() {
                                _tutarCtrl.text = '$m';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF07080B),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: secili
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF232833),
                                ),
                              ),
                              child: Text(
                                '$m TMT = ${formatTl(hesaplaAlemTvToTl(m.toDouble()))}',
                                style: TextStyle(
                                  color: secili
                                      ? Colors.white
                                      : const Color(0xFFD1D5DB),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tutarCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr ? 'Tutar (Manat)' : 'Mukdar (Manat)',
                          hintText: '50, 100, 150...',
                          hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF1F242E)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF07080B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF1F242E)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr
                                  ? 'Alem TV TL Tutarı:'
                                  : 'Alem TV TL mukdary:',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              formatTl(tlTutar),
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _adimRozeti('2'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '2. Banka ve IBAN Bilgileri'
                          : '2. Bank we IBAN maglumatlary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _bilgiSatiri(
                        baslik: tr ? 'Banka Adı' : 'Bankyň ady',
                        deger: bankaAdi,
                        ikon: Icons.account_balance_outlined,
                        onCopy: () => _kopyala(
                            tr ? 'Banka adı' : 'Bankyň ady', bankaAdi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'Ad Soyad' : 'Ady Familiýasy',
                        deger: hesapSahibi,
                        ikon: Icons.person_outline,
                        onCopy: () => _kopyala(
                            tr ? 'Ad Soyad' : 'Ady Familiýasy', hesapSahibi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'IBAN Numarası' : 'IBAN belgisi',
                        deger: ibanNo,
                        ikon: Icons.credit_card_outlined,
                        monospace: true,
                        onCopy: () => _kopyala(
                            tr ? 'IBAN numarası' : 'IBAN belgisi', ibanNo),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF141820),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF2D3340)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () {
                          final String hepsi = tr
                              ? 'Banka: $bankaAdi\nAd Soyad: $hesapSahibi\nIBAN: $ibanNo'
                              : 'Bank: $bankaAdi\nAdy Familiýasy: $hesapSahibi\nIBAN: $ibanNo';
                          _kopyala(
                              tr
                                  ? 'Tüm IBAN bilgileri'
                                  : 'Ähli IBAN maglumatlary',
                              hepsi);
                        },
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: Text(
                          tr
                              ? 'Tüm Bilgileri Kopyala'
                              : 'Ähli maglumatlary göçür',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _odemeTamamlandiOnayi,
                        onChanged: (v) =>
                            setState(() => _odemeTamamlandiOnayi = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          tr
                              ? 'Ödemeyi IBAN\'a yaptım (Onayınız olmadan işlem tamamlanmaz)'
                              : 'Tölegi IBAN-a geçirdim (Tassygyňyz bolmasa amal tamamlanmaz)',
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: const BoxDecoration(
              color: Color(0xFF07080A),
              border: Border(top: BorderSide(color: Color(0xFF181C24))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: formHazir
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF15181E),
                  foregroundColor:
                      formHazir ? Colors.white : const Color(0xFF6B7280),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: formHazir
                    ? () async {
                        playTone(
                          enabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          isSuccess: true,
                        );
                        final String manatStr = manat % 1 == 0
                            ? manat.toInt().toString()
                            : manat.toStringAsFixed(2);
                        await wpBildirimGonder(
                          context: context,
                          islem: 'Alem TV ($aboneNo)',
                          tutar: '$manatStr TMT (${formatTl(tlTutar)})',
                          not:
                              'Alem TV - $bankaAdi / $hesapSahibi - Kart/No: $aboneNo',
                          odemeYapildi: odemeOnayiGecerli,
                          telefon: widget.whatsappNumber,
                          soundEnabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          lang: widget.lang,
                          musteriTelefonu: aboneNo,
                          miktarManat: '$manatStr manat',
                          tutarTl: formatTl(tlTutar),
                          onKayitOlustur: widget.onKayitOlustur,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    : null,
                icon: const Icon(Icons.send, size: 19),
                label: Text(
                  tr
                      ? 'Ödeme Bildirimi Gönder (WhatsApp Business)'
                      : 'Töleg habaryny ugrat (WhatsApp Business)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class InternetPaketleriSayfasi extends StatefulWidget {
  final String whatsappNumber;
  final bool odemeZorunlu;
  final bool soundEnabled;
  final String toneStyle;
  final String bankName;
  final String accountHolder;
  final String ibanAccount;
  final String lang;
  final void Function(BildirimKaydi yeniKayit)? onKayitOlustur;

  const InternetPaketleriSayfasi({
    super.key,
    required this.whatsappNumber,
    this.odemeZorunlu = true,
    required this.soundEnabled,
    required this.toneStyle,
    required this.bankName,
    required this.accountHolder,
    required this.ibanAccount,
    this.lang = 'Türkçe',
    this.onKayitOlustur,
  });

  @override
  State<InternetPaketleriSayfasi> createState() =>
      _InternetPaketleriSayfasiState();
}

class _InternetPaketleriSayfasiState extends State<InternetPaketleriSayfasi> {
  final TextEditingController _telCtrl = TextEditingController();
  int _seciliIndex = 0;
  bool _odemeTamamlandiOnayi = false;

  static const List> _internetPaketleri = [
    {'paket': '50 MB', 'tl': 20},
    {'paket': '100 MB', 'tl': 40},
    {'paket': '250 MB', 'tl': 70},
    {'paket': '1.5 GB', 'tl': 200},
    {'paket': '4 GB', 'tl': 510},
    {'paket': '20 GB', 'tl': 610},
  ];

  @override
  void dispose() {
    _telCtrl.dispose();
    super.dispose();
  }

  Future<void> _kopyala(String etiket, String deger) async {
    final bool tr = widget.lang == 'Türkçe';
    await Clipboard.setData(ClipboardData(text: deger));
    playTone(
      enabled: widget.soundEnabled,
      toneStyle: widget.toneStyle,
      isSuccess: false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr ? '$etiket kopyalandı' : '$etiket göçürildi'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _adimRozeti(String numara) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: Color(0xFF141820),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          numara,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _bilgiSatiri({
    required String baslik,
    required String deger,
    required IconData ikon,
    required VoidCallback onCopy,
    bool monospace = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF07080B),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF1E232D)),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 19, color: const Color(0xFF9CA3AF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  deger,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: monospace ? 13 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: monospace ? 0.5 : 0.1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: Color(0xFFE5E7EB),
            ),
            tooltip: baslik,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = widget.lang == 'Türkçe';
    final String bankaAdi =
        widget.bankName.trim().isEmpty ? 'Garanti' : widget.bankName.trim();
    final String hesapSahibi = widget.accountHolder.trim().isEmpty
        ? 'UMYTJAN BALTAYEV'
        : widget.accountHolder.trim();
    final String ibanNo = widget.ibanAccount.trim().isEmpty
        ? 'TR06 0006 2000 0050 0006 8977 73'
        : widget.ibanAccount.trim();

    final Map<String, dynamic> seciliPaket = _internetPaketleri[_seciliIndex];
    final String paketAdi = seciliPaket['paket'] as String;
    final int tlFiyat = seciliPaket['tl'] as int;

    final String temizNo = _telCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final bool odemeOnayiGecerli = !widget.odemeZorunlu || _odemeTamamlandiOnayi;
    final bool formHazir = temizNo.isNotEmpty && odemeOnayiGecerli;

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07080A),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr ? 'İnternet Paketleri' : 'Internet Bukjalary',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                Row(
                  children: [
                    _adimRozeti('1'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '1. Numara ve İnternet Paketi'
                          : '1. Belgi we Internet bukjasy',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _telCtrl,
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr
                              ? 'Alıcının Telefon Numarası'
                              : 'Alyjynyň telefon belgisi',
                          labelStyle: const TextStyle(color: Color(0xFFD1D5DB)),
                          hintText: '+993',
                          prefixText: '+993 ',
                          prefixStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF282E3A),
                              width: 1.3,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr
                            ? 'İnternet Paketi Seçin'
                            : 'Internet bukjasyny saýlaň',
                        style: const TextStyle(
                          color: Color(0xFFD1D5DB),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        itemCount: _internetPaketleri.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 2.35,
                        ),
                        itemBuilder: (context, index) {
                          final pkg = _internetPaketleri[index];
                          final String ad = pkg['paket'] as String;
                          final int fiyat = pkg['tl'] as int;
                          final bool secili = _seciliIndex == index;

                          return InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: () {
                              playTone(
                                enabled: widget.soundEnabled,
                                toneStyle: widget.toneStyle,
                                isSuccess: false,
                              );
                              setState(() {
                                _seciliIndex = index;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? const Color(0xFF143522)
                                    : const Color(0xFF07080B),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: secili
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF232833),
                                  width: secili ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ad,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '$fiyat ₺',
                                    style: const TextStyle(
                                      color: Color(0xFF4ADE80),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF07080B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF1F242E)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr
                                  ? 'Seçili Paket ($paketAdi):'
                                  : 'Saýlanan bukja ($paketAdi):',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '$tlFiyat ₺',
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _adimRozeti('2'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '2. Banka ve IBAN Bilgileri'
                          : '2. Bank we IBAN maglumatlary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _bilgiSatiri(
                        baslik: tr ? 'Banka Adı' : 'Bankyň ady',
                        deger: bankaAdi,
                        ikon: Icons.account_balance_outlined,
                        onCopy: () => _kopyala(
                            tr ? 'Banka adı' : 'Bankyň ady', bankaAdi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'Ad Soyad' : 'Ady Familiýasy',
                        deger: hesapSahibi,
                        ikon: Icons.person_outline,
                        onCopy: () => _kopyala(
                            tr ? 'Ad Soyad' : 'Ady Familiýasy', hesapSahibi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'IBAN Numarası' : 'IBAN belgisi',
                        deger: ibanNo,
                        ikon: Icons.credit_card_outlined,
                        monospace: true,
                        onCopy: () => _kopyala(
                            tr ? 'IBAN numarası' : 'IBAN belgisi', ibanNo),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF141820),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF2D3340)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () {
                          final String hepsi = tr
                              ? 'Banka: $bankaAdi\nAd Soyad: $hesapSahibi\nIBAN: $ibanNo'
                              : 'Bank: $bankaAdi\nAdy Familiýasy: $hesapSahibi\nIBAN: $ibanNo';
                          _kopyala(
                              tr
                                  ? 'Tüm IBAN bilgileri'
                                  : 'Ähli IBAN maglumatlary',
                              hepsi);
                        },
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: Text(
                          tr
                              ? 'Tüm Bilgileri Kopyala'
                              : 'Ähli maglumatlary göçür',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _odemeTamamlandiOnayi,
                        onChanged: (v) =>
                            setState(() => _odemeTamamlandiOnayi = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          tr
                              ? 'Ödemeyi IBAN\'a yaptım (Onayınız olmadan işlem tamamlanmaz)'
                              : 'Tölegi IBAN-a geçirdim (Tassygyňyz bolmasa amal tamamlanmaz)',
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: const BoxDecoration(
              color: Color(0xFF07080A),
              border: Border(top: BorderSide(color: Color(0xFF181C24))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: formHazir
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF15181E),
                  foregroundColor:
                      formHazir ? Colors.white : const Color(0xFF6B7280),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: formHazir
                    ? () async {
                        playTone(
                          enabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          isSuccess: true,
                        );
                        await wpBildirimGonder(
                          context: context,
                          islem: 'İnternet Paketi - $paketAdi (+993 $temizNo)',
                          tutar: '$tlFiyat ₺',
                          not:
                              'İnternet Paketi ($paketAdi) - $bankaAdi / $hesapSahibi - Numara: +993$temizNo',
                          odemeYapildi: odemeOnayiGecerli,
                          telefon: widget.whatsappNumber,
                          soundEnabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          lang: widget.lang,
                          musteriTelefonu: temizNo,
                          miktarManat: paketAdi,
                          tutarTl: '$tlFiyat.00 ₺',
                          onKayitOlustur: widget.onKayitOlustur,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    : null,
                icon: const Icon(Icons.send, size: 19),
                label: Text(
                  tr
                      ? 'Ödeme Bildirimi Gönder (WhatsApp Business)'
                      : 'Töleg habaryny ugrat (WhatsApp Business)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BeletFilmOdemesiSayfasi extends StatefulWidget {
  final String whatsappNumber;
  final bool odemeZorunlu;
  final bool soundEnabled;
  final String toneStyle;
  final String bankName;
  final String accountHolder;
  final String ibanAccount;
  final String lang;
  final void Function(BildirimKaydi yeniKayit)? onKayitOlustur;

  const BeletFilmOdemesiSayfasi({
    super.key,
    required this.whatsappNumber,
    this.odemeZorunlu = true,
    required this.soundEnabled,
    required this.toneStyle,
    required this.bankName,
    required this.accountHolder,
    required this.ibanAccount,
    this.lang = 'Türkçe',
    this.onKayitOlustur,
  });

  @override
  State<BeletFilmOdemesiSayfasi> createState() =>
      _BeletFilmOdemesiSayfasiState();
}

class _BeletFilmOdemesiSayfasiState extends State<BeletFilmOdemesiSayfasi> {
  final TextEditingController _telCtrl = TextEditingController();
  final TextEditingController _tutarCtrl = TextEditingController(text: '50');
  bool _odemeTamamlandiOnayi = false;

  static const List> _beletPaketleri = [
    {'manat': 50, 'tl': 170, 'sureTr': '1 Aylık', 'sureTm': '1 Aýlyk'},
    {'manat': 100, 'tl': 340, 'sureTr': '2 Aylık', 'sureTm': '2 Aýlyk'},
    {'manat': 150, 'tl': 495, 'sureTr': '3 Aylık', 'sureTm': '3 Aýlyk'},
    {'manat': 200, 'tl': 665, 'sureTr': '4 Aylık', 'sureTm': '4 Aýlyk'},
  ];

  @override
  void dispose() {
    _telCtrl.dispose();
    _tutarCtrl.dispose();
    super.dispose();
  }

  Future<void> _kopyala(String etiket, String deger) async {
    final bool tr = widget.lang == 'Türkçe';
    await Clipboard.setData(ClipboardData(text: deger));
    playTone(
      enabled: widget.soundEnabled,
      toneStyle: widget.toneStyle,
      isSuccess: false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr ? '$etiket kopyalandı' : '$etiket göçürildi'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _adimRozeti(String numara) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: Color(0xFF141820),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          numara,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _bilgiSatiri({
    required String baslik,
    required String deger,
    required IconData ikon,
    required VoidCallback onCopy,
    bool monospace = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF07080B),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF1E232D)),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 19, color: const Color(0xFF9CA3AF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  deger,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: monospace ? 13 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: monospace ? 0.5 : 0.1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: Color(0xFFE5E7EB),
            ),
            tooltip: baslik,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = widget.lang == 'Türkçe';
    final String bankaAdi =
        widget.bankName.trim().isEmpty ? 'Garanti' : widget.bankName.trim();
    final String hesapSahibi = widget.accountHolder.trim().isEmpty
        ? 'UMYTJAN BALTAYEV'
        : widget.accountHolder.trim();
    final String ibanNo = widget.ibanAccount.trim().isEmpty
        ? 'TR06 0006 2000 0050 0006 8977 73'
        : widget.ibanAccount.trim();

    final String rawTutar = _tutarCtrl.text.trim().replaceAll(',', '.');
    final double manat = double.tryParse(rawTutar) ?? 0;
    final bool tutarGecerli = manat > 0;
    final String temizNo = _telCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final bool odemeOnayiGecerli = !widget.odemeZorunlu || _odemeTamamlandiOnayi;
    final bool formHazir =
        temizNo.isNotEmpty && tutarGecerli && odemeOnayiGecerli;
    final double tlTutar = hesaplaBeletFilmToTl(manat);

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07080A),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr ? 'Belet Film Ödemesi' : 'Belet Film Tölegi',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                Row(
                  children: [
                    _adimRozeti('1'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '1. Belet Film Paket ve Numara'
                          : '1. Belet Film bukja we belgi',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _telCtrl,
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr
                              ? 'Belet Film Telefon Numarası'
                              : 'Belet Film telefon belgisi',
                          labelStyle: const TextStyle(color: Color(0xFFD1D5DB)),
                          hintText: '+993',
                          prefixText: '+993 ',
                          prefixStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF282E3A),
                              width: 1.3,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr
                            ? 'Paket Seçin veya Manat Girin'
                            : 'Bukja saýlaň ýa-da Manat ýazyň',
                        style: const TextStyle(
                          color: Color(0xFFD1D5DB),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 2.35,
                        children: _beletPaketleri.map((pkg) {
                          final int m = pkg['manat'] as int;
                          final int tl = pkg['tl'] as int;
                          final String sure = (tr
                              ? pkg['sureTr']
                              : pkg['sureTm']) as String;
                          final bool secili = manat == m.toDouble();

                          return InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: () {
                              playTone(
                                enabled: widget.soundEnabled,
                                toneStyle: widget.toneStyle,
                                isSuccess: false,
                              );
                              setState(() {
                                _tutarCtrl.text = '$m';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? const Color(0xFF143522)
                                    : const Color(0xFF07080B),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: secili
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF232833),
                                  width: secili ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '$m Manat',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        sure,
                                        style: const TextStyle(
                                          color: Color(0xFF9CA3AF),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '= $tl ₺',
                                    style: const TextStyle(
                                      color: Color(0xFF4ADE80),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tutarCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr ? 'Tutar (Manat)' : 'Mukdar (Manat)',
                          hintText: '50, 100, 150, 200...',
                          hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF1F242E)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF07080B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF1F242E)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr
                                  ? 'Belet Film TL Tutarı:'
                                  : 'Belet Film TL mukdary:',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              formatTl(tlTutar),
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _adimRozeti('2'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '2. Banka ve IBAN Bilgileri'
                          : '2. Bank we IBAN maglumatlary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _bilgiSatiri(
                        baslik: tr ? 'Banka Adı' : 'Bankyň ady',
                        deger: bankaAdi,
                        ikon: Icons.account_balance_outlined,
                        onCopy: () => _kopyala(
                            tr ? 'Banka adı' : 'Bankyň ady', bankaAdi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'Ad Soyad' : 'Ady Familiýasy',
                        deger: hesapSahibi,
                        ikon: Icons.person_outline,
                        onCopy: () => _kopyala(
                            tr ? 'Ad Soyad' : 'Ady Familiýasy', hesapSahibi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'IBAN Numarası' : 'IBAN belgisi',
                        deger: ibanNo,
                        ikon: Icons.credit_card_outlined,
                        monospace: true,
                        onCopy: () => _kopyala(
                            tr ? 'IBAN numarası' : 'IBAN belgisi', ibanNo),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF141820),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF2D3340)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () {
                          final String hepsi = tr
                              ? 'Banka: $bankaAdi\nAd Soyad: $hesapSahibi\nIBAN: $ibanNo'
                              : 'Bank: $bankaAdi\nAdy Familiýasy: $hesapSahibi\nIBAN: $ibanNo';
                          _kopyala(
                              tr
                                  ? 'Tüm IBAN bilgileri'
                                  : 'Ähli IBAN maglumatlary',
                              hepsi);
                        },
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: Text(
                          tr
                              ? 'Tüm Bilgileri Kopyala'
                              : 'Ähli maglumatlary göçür',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _odemeTamamlandiOnayi,
                        onChanged: (v) =>
                            setState(() => _odemeTamamlandiOnayi = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          tr
                              ? 'Ödemeyi IBAN\'a yaptım (Onayınız olmadan işlem tamamlanmaz)'
                              : 'Tölegi IBAN-a geçirdim (Tassygyňyz bolmasa amal tamamlanmaz)',
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: const BoxDecoration(
              color: Color(0xFF07080A),
              border: Border(top: BorderSide(color: Color(0xFF181C24))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: formHazir
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF15181E),
                  foregroundColor:
                      formHazir ? Colors.white : const Color(0xFF6B7280),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: formHazir
                    ? () async {
                        playTone(
                          enabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          isSuccess: true,
                        );
                        final String manatStr = manat % 1 == 0
                            ? manat.toInt().toString()
                            : manat.toStringAsFixed(2);
                        await wpBildirimGonder(
                          context: context,
                          islem: 'Belet Film (+993 $temizNo)',
                          tutar: '$manatStr TMT (${formatTl(tlTutar)})',
                          not:
                              'Belet Film - $bankaAdi / $hesapSahibi - Numara: +993$temizNo',
                          odemeYapildi: odemeOnayiGecerli,
                          telefon: widget.whatsappNumber,
                          soundEnabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          lang: widget.lang,
                          musteriTelefonu: temizNo,
                          miktarManat: '$manatStr manat',
                          tutarTl: formatTl(tlTutar),
                          onKayitOlustur: widget.onKayitOlustur,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    : null,
                icon: const Icon(Icons.send, size: 19),
                label: Text(
                  tr
                      ? 'Ödeme Bildirimi Gönder (WhatsApp Business)'
                      : 'Töleg habaryny ugrat (WhatsApp Business)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfilAyarlarSayfasi extends StatefulWidget {
  final String userName;
  final String userGmail;
  final String userPhone;
  final String initialLang;
  final bool initialDarkMode;
  final bool initialSound;
  final String initialTone;
  final String bankName;
  final String accountHolder;
  final String ibanAccount;
  final String whatsappNumber;
  final void Function({
    required String lang,
    required bool darkMode,
    required bool sound,
    required String tone,
  }) onSave;
  final VoidCallback onLogout;

  const ProfilAyarlarSayfasi({
    super.key,
    required this.userName,
    required this.userGmail,
    required this.userPhone,
    required this.initialLang,
    required this.initialDarkMode,
    required this.initialSound,
    required this.initialTone,
    required this.bankName,
    required this.accountHolder,
    required this.ibanAccount,
    required this.whatsappNumber,
    required this.onSave,
    required this.onLogout,
  });

  @override
  State<ProfilAyarlarSayfasi> createState() => _ProfilAyarlarSayfasiState();
}

class _ProfilAyarlarSayfasiState extends State<ProfilAyarlarSayfasi> {
  late String _lang;
  late bool _darkMode;
  late bool _sound;
  late String _tone;

  static const List<String> _tonSecenekleri = [
    'Varsayılan',
    'Klasik Bildirim',
    'Yumuşak Tık',
  ];

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLang;
    _darkMode = widget.initialDarkMode;
    _sound = widget.initialSound;
    _tone = widget.initialTone;
  }

  void _kaydetVeKapat() {
    widget.onSave(
      lang: _lang,
      darkMode: _darkMode,
      sound: _sound,
      tone: _tone,
    );
    playTone(enabled: _sound, toneStyle: _tone, isSuccess: true);
    Navigator.pop(context);
  }

  void _bilgiPenceresiAc(String baslik, String icerik) {
    final bool tr = _lang == 'Türkçe';
    playTone(enabled: _sound, toneStyle: _tone, isSuccess: false);
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF12151C),
          title: Text(
            baslik,
            style: const TextStyle(color: Colors.white, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Text(
              icerik,
              style: const TextStyle(
                color: Color(0xFFD1D5DB),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr ? 'Tamam' : 'Bolýar'),
            ),
          ],
        );
      },
    );
  }

  void _iletisimPenceresiniAc() {
    final bool tr = _lang == 'Türkçe';
    playTone(enabled: _sound, toneStyle: _tone, isSuccess: false);
    final String hamNo = widget.whatsappNumber.trim().isEmpty
        ? '05414509294'
        : widget.whatsappNumber.trim();
    const String destekEposta = 'destek@alitoleg.com';

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1E26),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            tr ? 'Bizimle iletişime geçin' : 'Biz bilen habarlaşyň',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Navigator.pop(ctx);
                  wpBildirimGonder(
                    context: context,
                    islem: tr ? 'İletişim Penceresi' : 'Habarlaşmak penjiresi',
                    tutar: '-',
                    not: tr
                        ? 'WhatsApp Business iletişim talebi'
                        : 'WhatsApp Business haýyşy',
                    odemeYapildi: true,
                    telefon: hamNo,
                    soundEnabled: _sound,
                    toneStyle: _tone,
                    lang: _lang,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_rounded,
                        color: Color(0xFF4ADE80),
                        size: 22,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'WhatsApp Business',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hamNo,
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: destekEposta),
                  );
                  playTone(
                    enabled: _sound,
                    toneStyle: _tone,
                    isSuccess: false,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr
                              ? 'E-posta adresi kopyalandı'
                              : 'E-poçta salgysy göçürildi',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mail_rounded,
                        color: Color(0xFFFB7185),
                        size: 22,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr ? 'E-posta' : 'E-poçta',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              destekEposta,
                              style: TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                tr ? 'Kapat' : 'Ýap',
                style: const TextStyle(
                  color: Color(0xFF38BDF8),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _cikisYapOnayi() async {
    final bool tr = _lang == 'Türkçe';
    playTone(enabled: _sound, toneStyle: _tone, isSuccess: false);
    final bool? onay = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF12151C),
          title: Text(
            tr ? 'Çıkış Yap' : 'Çyk',
            style: const TextStyle(color: Colors.white),
          ),
          content: Text(
            tr
                ? 'Oturumdan çıkış yapıp giriş ekranına dönmek istiyor musunuz?'
                : 'Ulgamdan çykyp giriş sahypasyna dolanmak isleýärsiňizmi?',
            style: const TextStyle(color: Color(0xFFD1D5DB)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr ? 'İptal' : 'Goýbolsun'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB91C1C),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr ? 'Çıkış Yap' : 'Çyk'),
            ),
          ],
        );
      },
    );
    if (onay == true && mounted) {
      widget.onLogout();
    }
  }

  Widget _menuSatiri({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 19, color: const Color(0xFF9CA3AF)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: Color(0xFF9CA3AF),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = _lang == 'Türkçe';

    return Scaffold(
      backgroundColor: const Color(0xFF06080C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06080C),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Profil',
          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _kaydetVeKapat,
            child: Text(
              tr ? 'Kaydet' : 'Ýatda sakla',
              style: const TextStyle(
                color: Color(0xFF38BDF8),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E2A3A),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF1F4D66)),
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 30,
                    color: Color(0xFF7DD3FC),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.userGmail,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.userPhone,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0D1016),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1B202B)),
            ),
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.translate,
                          size: 19, color: Color(0xFF9CA3AF)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr ? 'Dil' : 'Dil',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _lang,
                          dropdownColor: const Color(0xFF141821),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Türkçe',
                              child: Text('Türkçe'),
                            ),
                            DropdownMenuItem(
                              value: 'Türkmençe',
                              child: Text('Türkmençe'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() => _lang = val);
                            playTone(
                              enabled: _sound,
                              toneStyle: _tone,
                              isSuccess: false,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                SwitchListTile(
                  value: _darkMode,
                  onChanged: (v) {
                    setState(() => _darkMode = v);
                    playTone(
                      enabled: _sound,
                      toneStyle: _tone,
                      isSuccess: false,
                    );
                  },
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    size: 19,
                    color: Color(0xFF9CA3AF),
                  ),
                  title: Text(
                    tr ? 'Karanlık Mod' : 'Garaňky reňk',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                SwitchListTile(
                  value: _sound,
                  onChanged: (v) {
                    setState(() => _sound = v);
                    if (v) {
                      playTone(enabled: true, toneStyle: _tone, isSuccess: true);
                    }
                  },
                  secondary: const Icon(
                    Icons.volume_up_outlined,
                    size: 19,
                    color: Color(0xFF9CA3AF),
                  ),
                  title: Text(
                    tr ? 'Ses Tonları' : 'Ses sazlamalary',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.music_note_outlined,
                          size: 19, color: Color(0xFF9CA3AF)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr ? 'Ses Tonu Seçimi' : 'Ses görnüşi',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _tone,
                          dropdownColor: const Color(0xFF141821),
                          style: const TextStyle(
                            color: Color(0xFF38BDF8),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          items: _tonSecenekleri
                              .map(
                                (t) => DropdownMenuItem<String>(
                                  value: t,
                                  child: Text(t),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() => _tone = val);
                            playTone(
                              enabled: _sound,
                              toneStyle: _tone,
                              isSuccess: true,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1016),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1B202B)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lock_outline,
                        size: 18, color: Color(0xFF4ADE80)),
                    const SizedBox(width: 8),
                    Text(
                      tr
                          ? 'Resmi Ödeme & Sistem Bilgileri (Salt Okunur)'
                          : 'Resmi töleg we ulgam maglumatlary (Üýtgedip bolmaýar)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${tr ? "Banka" : "Bank"}: ${widget.bankName}',
                  style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  '${tr ? "Hesap Sahibi" : "Hasap eýesi"}: ${widget.accountHolder}',
                  style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  'IBAN: ${widget.ibanAccount}',
                  style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  'WhatsApp Business: ${widget.whatsappNumber}',
                  style: const TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0D1016),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF1B202B)),
            ),
            child: Column(
              children: [
                _menuSatiri(
                  icon: Icons.description_outlined,
                  title: tr ? 'Kullanım Koşulları' : 'Ulanyş şertleri',
                  onTap: () => _bilgiPenceresiAc(
                    tr ? 'Kullanım Koşulları' : 'Ulanyş şertleri',
                    tr
                        ? 'Ödeme yapılmadan ve WhatsApp Business üzerinden onay verilmeden hiçbir işlem tamamlanmaz.'
                        : 'Töleg geçirilmän we WhatsApp Business arkaly tassyklanman hiç bir amal tamamlanmaýar.',
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                _menuSatiri(
                  icon: Icons.info_outline,
                  title: tr ? 'Gizlilik Politikası' : 'Gizlinlik syýasaty',
                  onTap: () => _bilgiPenceresiAc(
                    tr ? 'Gizlilik Politikası' : 'Gizlinlik syýasaty',
                    tr
                        ? 'Girilen Gmail, telefon numarası, tutar ve not bilgileri yalnızca işlem bildirimi oluşturmak amacıyla kullanılır; üçüncü kişilerle paylaşılmaz.'
                        : 'Girizilen Gmail, telefon belgisi, mukdar we bellik maglumatlary diňe amal habaryny ugratmak üçin ulanylýar.',
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                _menuSatiri(
                  icon: Icons.local_shipping_outlined,
                  title: tr
                      ? 'Teslimat ve İade Şartları'
                      : 'Gowşuryş we yzyna gaýtaryş',
                  onTap: () => _bilgiPenceresiAc(
                    tr
                        ? 'Teslimat ve İade Şartları'
                        : 'Gowşuryş we yzyna gaýtaryş',
                    tr
                        ? 'Dijital bakiye, internet paketi, Wi-Fi, Terminal, Bölet ve Alem TV yüklemeleri dekont doğrulamasının ardından işleme alınır.'
                        : 'Hasap doldurma, internet, Wi-Fi, Terminal, Bölet we Alem TV tölegleri kwitansiýa tassyklanansoň ýerine ýetirilýär.',
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                _menuSatiri(
                  icon: Icons.article_outlined,
                  title: tr
                      ? 'Mesafeli Satış Sözleşmesi'
                      : 'Aralyk söwda şertnamasy',
                  onTap: () => _bilgiPenceresiAc(
                    tr
                        ? 'Mesafeli Satış Sözleşmesi'
                        : 'Aralyk söwda şertnamasy',
                    tr
                        ? 'Hizmet bedeli Manat–TL tarifesine göre hesaplanır ve ödeme onayı sonrasında talep edilen abonelik/numara üzerine tanımlanır.'
                        : 'Hyzmat bahasy Manat–TL nyrhnamasyna görä hasaplanýar we töleg tassyklanansoň degişli belgä geçirilýär.',
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                _menuSatiri(
                  icon: Icons.verified_outlined,
                  title: tr ? 'Hakkımızda' : 'Biz hakda',
                  onTap: () => _bilgiPenceresiAc(
                    tr ? 'Hakkımızda' : 'Biz hakda',
                    tr
                        ? 'Ali töleg — TM CELL, İnternet GB, Wi-Fi, Terminal, Bölet ve Alem TV ödemeleri için hızlı bildirim ve hesap bilgi arayüzü.'
                        : 'Ali töleg — TM CELL, Internet GB, Wi-Fi, Terminal, Bölet we Alem TV tölegleri üçin amatly ulgam.',
                  ),
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                _menuSatiri(
                  icon: Icons.help_outline,
                  title: tr ? 'Bizimle iletişime geçin' : 'Biz bilen habarlaşyň',
                  onTap: _iletisimPenceresiniAc,
                ),
                const Divider(color: Color(0xFF181D27), height: 1),
                _menuSatiri(
                  icon: Icons.support_agent_outlined,
                  title: tr ? 'Destek Merkezi' : 'Goldaw merkezi',
                  onTap: () => _bilgiPenceresiAc(
                    tr ? 'Destek Merkezi' : 'Goldaw merkezi',
                    tr
                        ? 'Ödeme dekontu veya işlem durumu için WhatsApp Business üzerinden destek hattına ulaşabilir, üstteki yenile butonu ile güncel ayarları çekebilirsiniz.'
                        : 'Töleg çekini ýa-da amalyň ýagdaýyny anyklamak üçin WhatsApp Business arkaly habarlaşyp bilersiňiz.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF991B1B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _cikisYapOnayi,
            icon: const Icon(Icons.logout, size: 18),
            label: Text(
              tr ? 'Çıkış Yap' : 'Çyk',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class TmcellOdemesiSayfasi extends StatefulWidget {
  final double manatTlKuru;
  final String whatsappNumber;
  final bool odemeZorunlu;
  final bool soundEnabled;
  final String toneStyle;
  final String bankName;
  final String accountHolder;
  final String ibanAccount;
  final String lang;
  final void Function(BildirimKaydi yeniKayit)? onKayitOlustur;

  const TmcellOdemesiSayfasi({
    super.key,
    required this.manatTlKuru,
    required this.whatsappNumber,
    this.odemeZorunlu = true,
    required this.soundEnabled,
    required this.toneStyle,
    required this.bankName,
    required this.accountHolder,
    required this.ibanAccount,
    this.lang = 'Türkçe',
    this.onKayitOlustur,
  });

  @override
  State<TmcellOdemesiSayfasi> createState() => _TmcellOdemesiSayfasiState();
}

class _TmcellOdemesiSayfasiState extends State<TmcellOdemesiSayfasi> {
  final TextEditingController _telCtrl = TextEditingController();
  final TextEditingController _tutarCtrl = TextEditingController();
  bool _odemeTamamlandiOnayi = false;

  static const List<int> _hizliTutarlar = [
    10,
    20,
    30,
    40,
    50,
    100,
    200,
    300,
    400,
    500,
  ];

  @override
  void dispose() {
    _telCtrl.dispose();
    _tutarCtrl.dispose();
    super.dispose();
  }

  Future<void> _kopyala(String etiket, String deger) async {
    final bool tr = widget.lang == 'Türkçe';
    await Clipboard.setData(ClipboardData(text: deger));
    playTone(
      enabled: widget.soundEnabled,
      toneStyle: widget.toneStyle,
      isSuccess: false,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr ? '$etiket kopyalandı' : '$etiket göçürildi'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _adimRozeti(String numara) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: Color(0xFF141820),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          numara,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _bilgiSatiri({
    required String baslik,
    required String deger,
    required IconData ikon,
    required VoidCallback onCopy,
    bool monospace = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF07080B),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF1E232D)),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 19, color: const Color(0xFF9CA3AF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  deger,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: monospace ? 13 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: monospace ? 0.5 : 0.1,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              size: 19,
              color: Color(0xFFE5E7EB),
            ),
            tooltip: baslik,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool tr = widget.lang == 'Türkçe';
    final String bankaAdi =
        widget.bankName.trim().isEmpty ? 'Garanti' : widget.bankName.trim();
    final String hesapSahibi = widget.accountHolder.trim().isEmpty
        ? 'UMYTJAN BALTAYEV'
        : widget.accountHolder.trim();
    final String ibanNo = widget.ibanAccount.trim().isEmpty
        ? 'TR06 0006 2000 0050 0006 8977 73'
        : widget.ibanAccount.trim();

    final String rawTutar = _tutarCtrl.text.trim().replaceAll(',', '.');
    final double manat = double.tryParse(rawTutar) ?? 0;
    final bool tutarGecerli = manat > 0;
    final String temizNo = _telCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final bool odemeOnayiGecerli = !widget.odemeZorunlu || _odemeTamamlandiOnayi;
    final bool formHazir =
        temizNo.isNotEmpty && tutarGecerli && odemeOnayiGecerli;
    final double tlTutar =
        hesaplaManatToTl(manat, varsayilanKur: widget.manatTlKuru);

    return Scaffold(
      backgroundColor: const Color(0xFF07080A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07080A),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr ? 'TMCELL Ödemesi' : 'TMCELL Tölegi',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [
                Row(
                  children: [
                    _adimRozeti('1'),
                    const SizedBox(width: 10),
                    Text(
                      tr ? '1. Ödeme Bilgileri' : '1. Töleg maglumatlary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _telCtrl,
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr
                              ? 'Alıcının Telefon Numarası'
                              : 'Alyjynyň telefon belgisi',
                          labelStyle: const TextStyle(color: Color(0xFFD1D5DB)),
                          hintText: '+993',
                          prefixText: '+993 ',
                          prefixStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF282E3A),
                              width: 1.3,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _tutarCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: tr ? 'Tutar (Manat)' : 'Mukdar (Manat)',
                          hintText: tr
                              ? 'Örn: 5, 30, 400...'
                              : 'Mysal: 5, 30, 400...',
                          hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                          filled: true,
                          fillColor: const Color(0xFF07080B),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF1F242E)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _hizliTutarlar.map((m) {
                          final bool secili = manat == m.toDouble();
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              playTone(
                                enabled: widget.soundEnabled,
                                toneStyle: widget.toneStyle,
                                isSuccess: false,
                              );
                              setState(() {
                                _tutarCtrl.text = '$m';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF07080B),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: secili
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF232833),
                                ),
                              ),
                              child: Text(
                                '$m TMT = ${formatTl(hesaplaManatToTl(m.toDouble(), varsayilanKur: widget.manatTlKuru))}',
                                style: TextStyle(
                                  color: secili
                                      ? Colors.white
                                      : const Color(0xFFD1D5DB),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF07080B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF1F242E)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr ? 'Ödenecek TL Tutarı:' : 'Tölenjek TL mukdary:',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              formatTl(tlTutar),
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _adimRozeti('2'),
                    const SizedBox(width: 10),
                    Text(
                      tr
                          ? '2. Banka ve IBAN Bilgileri'
                          : '2. Bank we IBAN maglumatlary',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1014),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1D212A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _bilgiSatiri(
                        baslik: tr ? 'Banka Adı' : 'Bankyň ady',
                        deger: bankaAdi,
                        ikon: Icons.account_balance_outlined,
                        onCopy: () => _kopyala(
                            tr ? 'Banka adı' : 'Bankyň ady', bankaAdi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'Ad Soyad' : 'Ady Familiýasy',
                        deger: hesapSahibi,
                        ikon: Icons.person_outline,
                        onCopy: () => _kopyala(
                            tr ? 'Ad Soyad' : 'Ady Familiýasy', hesapSahibi),
                      ),
                      const SizedBox(height: 10),
                      _bilgiSatiri(
                        baslik: tr ? 'IBAN Numarası' : 'IBAN belgisi',
                        deger: ibanNo,
                        ikon: Icons.credit_card_outlined,
                        monospace: true,
                        onCopy: () => _kopyala(
                            tr ? 'IBAN numarası' : 'IBAN belgisi', ibanNo),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF141820),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF2D3340)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        onPressed: () {
                          final String hepsi = tr
                              ? 'Banka: $bankaAdi\nAd Soyad: $hesapSahibi\nIBAN: $ibanNo'
                              : 'Bank: $bankaAdi\nAdy Familiýasy: $hesapSahibi\nIBAN: $ibanNo';
                          _kopyala(
                              tr
                                  ? 'Tüm IBAN bilgileri'
                                  : 'Ähli IBAN maglumatlary',
                              hepsi);
                        },
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: Text(
                          tr
                              ? 'Tüm Bilgileri Kopyala'
                              : 'Ähli maglumatlary göçür',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _odemeTamamlandiOnayi,
                        onChanged: (v) =>
                            setState(() => _odemeTamamlandiOnayi = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          tr
                              ? 'Ödemeyi IBAN\'a yaptım (Onayınız olmadan işlem tamamlanmaz)'
                              : 'Tölegi IBAN-a geçirdim (Tassygyňyz bolmasa amal tamamlanmaz)',
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: const BoxDecoration(
              color: Color(0xFF07080A),
              border: Border(top: BorderSide(color: Color(0xFF181C24))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: formHazir
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF15181E),
                  foregroundColor:
                      formHazir ? Colors.white : const Color(0xFF6B7280),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: formHazir
                    ? () async {
                        playTone(
                          enabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          isSuccess: true,
                        );
                        final String manatStr = manat % 1 == 0
                            ? manat.toInt().toString()
                            : manat.toStringAsFixed(2);
                        await wpBildirimGonder(
                          context: context,
                          islem: 'TM CELL (+993 $temizNo)',
                          tutar: '$manatStr TMT (${formatTl(tlTutar)})',
                          not:
                              '$bankaAdi / $hesapSahibi - Numara: +993$temizNo',
                          odemeYapildi: odemeOnayiGecerli,
                          telefon: widget.whatsappNumber,
                          soundEnabled: widget.soundEnabled,
                          toneStyle: widget.toneStyle,
                          lang: widget.lang,
                          musteriTelefonu: temizNo,
                          miktarManat: '$manatStr manat',
                          tutarTl: formatTl(tlTutar),
                          onKayitOlustur: widget.onKayitOlustur,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    : null,
                icon: const Icon(Icons.send, size: 19),
                label: Text(
                  tr
                      ? 'Ödeme Bildirimi Gönder (WhatsApp Business)'
                      : 'Töleg habaryny ugrat (WhatsApp Business)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
