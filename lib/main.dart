import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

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
    try {
      final uri = Uri.parse(
        '$_configUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final response = await http
          .get(uri, headers: {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    } catch (_) {}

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
  required String islem,
  required String tutar,
  required String not,
  bool gecseSuratIberilsin = false,
  String telefon = "905414509294",
}) async {
  final String cleanPhone = telefon.replaceAll(RegExp(r'[^0-9]'), '');
  final String targetPhone = cleanPhone.isEmpty ? "905414509294" : cleanPhone;
  final String suratDurumu = gecseSuratIberilsin
      ? "HAWA (Islem bitende surat iber)"
      : "Yok";
  final String mesaj =
      "Yeni Islem Talebi\n"
      "Islem: $islem\n"
      "Tutar: $tutar\n"
      "Surat iberilsin: $suratDurumu\n"
      "Not: $not";

  final Uri uri = Uri.parse(
    "https://wa.me/$targetPhone?text=${Uri.encodeComponent(mesaj)}",
  );

  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

void main() {
  runApp(const TmcellToleglerApp());
}

class TmcellToleglerApp extends StatelessWidget {
  const TmcellToleglerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TMCell Tölegler',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF070C18),
      ),
      home: const MainShellScreen(),
    );
  }
}

class PeriodStat {
  final String avg;
  final String count;

  const PeriodStat({required this.avg, required this.count});
}

class PricePackage {
  final String label;
  final String priceTl;
  final double? manatValue;
  final double? tlValue;

  const PricePackage({
    required this.label,
    required this.priceTl,
    this.manatValue,
    this.tlValue,
  });
}

class WifiRegionCode {
  final String region;
  final String place;
  final String code;

  const WifiRegionCode({
    required this.region,
    required this.place,
    required this.code,
  });
}

class ServiceItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentStart;
  final Color accentEnd;
  final List<PricePackage> packages;
  final bool allowCustomManat;
  final bool useLandlinePrefix;
  final String customUnitLabel;
  final String customHintText;
  final double fallbackRate;

  const ServiceItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentStart,
    required this.accentEnd,
    required this.packages,
    this.allowCustomManat = true,
    this.useLandlinePrefix = false,
    this.customUnitLabel = 'manat',
    this.customHintText = 'Näçe manat? (meselem: 5)',
    this.fallbackRate = 3.4,
  });
}

class PaymentItem {
  final String id;
  final String service;
  final String target;
  final String amountText;
  final String time;
  final String date;
  final DateTime createdAt;
  final String source;
  final bool urgent;
  final bool sendPhoto;
  final String? scheduledTime;
  bool isPaidAndCompleted;
  String? completedAtTime;

  PaymentItem({
    required this.id,
    required this.service,
    required this.target,
    required this.amountText,
    required this.time,
    required this.date,
    required this.createdAt,
    this.source = 'Müşderi',
    this.urgent = false,
    this.sendPhoto = false,
    this.scheduledTime,
    this.isPaidAndCompleted = false,
    this.completedAtTime,
  });

  String get detailSummary {
    final parts = <String>['Çeşme: $source', 'Wagt: $date $time'];
    if (urgent) parts.add('Gyssagly');
    if (sendPhoto) parts.add('Surat iberilsin');
    if (scheduledTime != null && scheduledTime!.isNotEmpty) {
      parts.add('Sagat: $scheduledTime');
    }
    if (isPaidAndCompleted && completedAtTime != null) {
      parts.add('Tassyklandy: $completedAtTime');
    }
    return parts.join(' · ');
  }
}

class ChatMessageItem {
  final String id;
  final String customerPhone;
  final String senderRole;
  final String message;
  final String time;
  final bool isReceiptNotice;

  const ChatMessageItem({
    required this.id,
    required this.customerPhone,
    required this.senderRole,
    required this.message,
    required this.time,
    this.isReceiptNotice = false,
  });
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  static const String adminPin = '2026';

  static const List<WifiRegionCode> _wifiCodes = [
    WifiRegionCode(region: 'Aşgabat', place: 'Şäher', code: '12'),
    WifiRegionCode(region: 'Aşgabat', place: 'Büzmeýin / Çoganly', code: '12'),
    WifiRegionCode(region: 'Ahal', place: 'Änew / Ak bugdaý', code: '137'),
    WifiRegionCode(region: 'Ahal', place: 'Gökdepe', code: '132'),
    WifiRegionCode(region: 'Ahal', place: 'Tejen', code: '135'),
    WifiRegionCode(region: 'Ahal', place: 'Bäherden', code: '131'),
    WifiRegionCode(region: 'Ahal', place: 'Kaka', code: '133'),
    WifiRegionCode(region: 'Ahal', place: 'Sarahs', code: '136'),
    WifiRegionCode(region: 'Ahal', place: 'Babadaýhan', code: '134'),
    WifiRegionCode(region: 'Balkan', place: 'Balkanabat', code: '222'),
    WifiRegionCode(region: 'Balkan', place: 'Türkmenbaşy', code: '243'),
    WifiRegionCode(region: 'Balkan', place: 'Serdar', code: '246'),
    WifiRegionCode(region: 'Balkan', place: 'Magtymguly', code: '247'),
    WifiRegionCode(region: 'Balkan', place: 'Esenguly', code: '242'),
    WifiRegionCode(region: 'Balkan', place: 'Bereket', code: '244'),
    WifiRegionCode(region: 'Balkan', place: 'Gumdag', code: '245'),
    WifiRegionCode(region: 'Balkan', place: 'Garabogaz', code: '248'),
    WifiRegionCode(region: 'Daşoguz', place: 'Daşoguz ş.', code: '322'),
    WifiRegionCode(region: 'Daşoguz', place: 'Köneürgenç', code: '347'),
    WifiRegionCode(region: 'Daşoguz', place: 'Boldumsaz', code: '342'),
    WifiRegionCode(region: 'Daşoguz', place: 'Görogly', code: '344'),
    WifiRegionCode(region: 'Daşoguz', place: 'Akdepe', code: '341'),
    WifiRegionCode(region: 'Daşoguz', place: 'S. Türkmenbaşy', code: '348'),
    WifiRegionCode(region: 'Daşoguz', place: 'Şabat', code: '346'),
    WifiRegionCode(region: 'Daşoguz', place: 'Ruhubelent', code: '345'),
    WifiRegionCode(region: 'Lebap', place: 'Türkmenabat', code: '422'),
    WifiRegionCode(region: 'Lebap', place: 'Kerki', code: '444'),
    WifiRegionCode(region: 'Lebap', place: 'Farap', code: '464'),
    WifiRegionCode(region: 'Lebap', place: 'Çärjew', code: '462'),
    WifiRegionCode(region: 'Lebap', place: 'Darganata', code: '463'),
    WifiRegionCode(region: 'Lebap', place: 'Dänew', code: '465'),
    WifiRegionCode(region: 'Lebap', place: 'Halaç', code: '466'),
    WifiRegionCode(region: 'Lebap', place: 'Hojambaz', code: '467'),
    WifiRegionCode(region: 'Lebap', place: 'Köýtendag', code: '468'),
    WifiRegionCode(region: 'Lebap', place: 'Saýat', code: '469'),
    WifiRegionCode(region: 'Mary', place: 'Mary ş.', code: '522'),
    WifiRegionCode(region: 'Mary', place: 'Baýramaly', code: '564'),
    WifiRegionCode(region: 'Mary', place: 'Sakarçäge', code: '568'),
    WifiRegionCode(region: 'Mary', place: 'Ýolöten', code: '569'),
    WifiRegionCode(region: 'Mary', place: 'Murgap', code: '566'),
    WifiRegionCode(region: 'Mary', place: 'Serhetabat', code: '567'),
    WifiRegionCode(region: 'Mary', place: 'Türkmengala', code: '570'),
    WifiRegionCode(region: 'Mary', place: 'Tagtabazar', code: '565'),
    WifiRegionCode(region: 'Mary', place: 'Wekilbazar', code: '563'),
    WifiRegionCode(region: 'Mary', place: 'Garagum', code: '562'),
    WifiRegionCode(region: 'Mary', place: 'Oguzhan', code: '561'),
  ];

  static const List<String> _periods = ['1 sagat', '3 sagat', 'Şu gün'];
  static const List<String> _reportFilters = [
    'Şu gün',
    'Düýn',
    'Şu hepde',
    'Şu aý',
    'Sene saýla',
  ];
  static const List<String> _statusFilters = [
    'Hemmesi',
    'Tamamlanan',
    'Garaşýan',
  ];

  static const List<PeriodStat> _periodStats = [
    PeriodStat(avg: '6 min 45 s', count: '11 töleg'),
    PeriodStat(avg: '5 min 20 s', count: '28 töleg'),
    PeriodStat(avg: '4 min 55 s', count: '64 töleg'),
  ];

  static const List<ServiceItem> _services = [
    ServiceItem(
      title: 'TM Cell Tölegleri',
      subtitle: '10 manat = 40 ₺ · 100 manat = 320 ₺ · 500 manat = 1.500 ₺',
      icon: Icons.smartphone,
      accentStart: Color(0xFF182C58),
      accentEnd: Color(0xFF234B8A),
      packages: [
        PricePackage(label: '10 manat', priceTl: '40 ₺', manatValue: 10, tlValue: 40),
        PricePackage(label: '20 manat', priceTl: '80 ₺', manatValue: 20, tlValue: 80),
        PricePackage(label: '30 manat', priceTl: '115 ₺', manatValue: 30, tlValue: 115),
        PricePackage(label: '40 manat', priceTl: '150 ₺', manatValue: 40, tlValue: 150),
        PricePackage(label: '50 manat', priceTl: '160 ₺', manatValue: 50, tlValue: 160),
        PricePackage(label: '100 manat', priceTl: '320 ₺', manatValue: 100, tlValue: 320),
        PricePackage(label: '200 manat', priceTl: '615 ₺', manatValue: 200, tlValue: 615),
        PricePackage(label: '300 manat', priceTl: '920 ₺', manatValue: 300, tlValue: 920),
        PricePackage(label: '400 manat', priceTl: '1.210 ₺', manatValue: 400, tlValue: 1210),
        PricePackage(label: '500 manat', priceTl: '1.500 ₺', manatValue: 500, tlValue: 1500),
      ],
    ),
    ServiceItem(
      title: 'Wi-Fi Tölegleri',
      subtitle: '50 manat = 170 ₺ · 100 manat = 340 ₺ · 250 manat = 830 ₺',
      icon: Icons.wifi,
      accentStart: Color(0xFF2B1C54),
      accentEnd: Color(0xFF472C85),
      useLandlinePrefix: true,
      packages: [
        PricePackage(label: '50 manat', priceTl: '170 ₺', manatValue: 50, tlValue: 170),
        PricePackage(label: '100 manat', priceTl: '340 ₺', manatValue: 100, tlValue: 340),
        PricePackage(label: '150 manat', priceTl: '500 ₺', manatValue: 150, tlValue: 500),
        PricePackage(label: '200 manat', priceTl: '660 ₺', manatValue: 200, tlValue: 660),
        PricePackage(label: '250 manat', priceTl: '830 ₺', manatValue: 250, tlValue: 830),
      ],
    ),
    ServiceItem(
      title: 'İnternet Bukjalary',
      subtitle: '50 MB = 20 ₺ · 1.5 GB = 200 ₺ · 20 GB = 610 ₺',
      icon: Icons.language,
      accentStart: Color(0xFF12324A),
      accentEnd: Color(0xFF1B5778),
      packages: [
        PricePackage(label: '50 MB', priceTl: '20 ₺', manatValue: 50, tlValue: 20),
        PricePackage(label: '100 MB', priceTl: '40 ₺', manatValue: 100, tlValue: 40),
        PricePackage(label: '250 MB', priceTl: '70 ₺', manatValue: 250, tlValue: 70),
        PricePackage(label: '1.5 GB', priceTl: '200 ₺', manatValue: 150, tlValue: 200),
        PricePackage(label: '4 GB', priceTl: '510 ₺', manatValue: 400, tlValue: 510),
        PricePackage(label: '20 GB', priceTl: '610 ₺', manatValue: 500, tlValue: 610),
      ],
    ),
    ServiceItem(
      title: 'Belet Film Tölegleri',
      subtitle: '50 manat = 170 ₺ · 100 manat = 340 ₺ · 200 manat = 665 ₺',
      icon: Icons.movie,
      accentStart: Color(0xFF3E3115),
      accentEnd: Color(0xFF6B5220),
      packages: [
        PricePackage(label: '50 manat', priceTl: '170 ₺', manatValue: 50, tlValue: 170),
        PricePackage(label: '100 manat', priceTl: '340 ₺', manatValue: 100, tlValue: 340),
        PricePackage(label: '150 manat', priceTl: '495 ₺', manatValue: 150, tlValue: 495),
        PricePackage(label: '200 manat', priceTl: '665 ₺', manatValue: 200, tlValue: 665),
      ],
    ),
    ServiceItem(
      title: 'Alem TV Tölegi',
      subtitle: '50 manat = 210 ₺',
      icon: Icons.tv,
      accentStart: Color(0xFF1C2336),
      accentEnd: Color(0xFF2C3754),
      fallbackRate: 4.2,
      packages: [
        PricePackage(label: '50 manat', priceTl: '210 ₺', manatValue: 50, tlValue: 210),
      ],
    ),
    ServiceItem(
      title: 'Terminal Tölegi',
      subtitle: '100 manat = 340 ₺',
      icon: Icons.credit_card,
      accentStart: Color(0xFF11353B),
      accentEnd: Color(0xFF1B5B61),
      packages: [
        PricePackage(label: '100 manat', priceTl: '340 ₺', manatValue: 100, tlValue: 340),
      ],
    ),
  ];

  static const List<String> _customerQuickPrompts = [
    'IBAN hasabyna töleg etdim, çek/dekuwuny iberdim.',
    'Salam, töleg geçirmek isleýärin.',
    'Kömek we şikaýat üçin ýazýaryn.',
  ];

  static const List<String> _adminQuickReplies = [
    'Salam! Çekiňiz/dekuwuňyz alyndy we barlanýar.',
    'Salam! Tölegiňiz geçirildi, sag boluň.',
    'Gyssagly tölegiňiz nobata alyndy, tiz wagtda geçer.',
  ];

  String ibanAccount = 'TR06 0006 2000 0050 0006 8977 73';
  String accountHolder = 'UMYTJAN BALTAYEV';
  String bankName = 'Garanti';
  String whatsappNumber = '+905414509294';

  String activeAlertNotice =
      'Üns beriň: Töleg geçireniňizde IBAN hasabyna ugradan çek/dekuwuny ibermegi ýatdan çykarmaň.';
  bool showAlertBanner = true;
  bool soundEnabled = true;
  String composerRole = 'customer';

  int currentTab = 0;
  int selectedPeriodIndex = 0;
  int selectedReportFilter = 0;
  int selectedStatusFilter = 0;
  DateTime? customReportDate;
  ServiceItem? selectedService;
  String latestWhatsappSummary = '';

  late final List<PaymentItem> manualPaymentList = [
    PaymentItem(
      id: 'm-5',
      service: 'TM CELL TÖLEGLERI',
      target: '63418290',
      amountText: '50 manat · 160 ₺',
      time: '21:10',
      date: '06.12',
      createdAt: DateTime(2026, 12, 6, 21, 10),
      source: 'Müşderi',
      urgent: true,
      sendPhoto: true,
    ),
    PaymentItem(
      id: 'm-6',
      service: 'İNTERNET BUKJALARY',
      target: '65902134',
      amountText: '1.5 GB · 200 ₺',
      time: '20:48',
      date: '06.12',
      createdAt: DateTime(2026, 12, 6, 20, 48),
      source: 'Müşderi',
      isPaidAndCompleted: true,
      completedAtTime: '20:52',
    ),
    PaymentItem(
      id: 'm-1',
      service: 'TM CELL TÖLEGLERI',
      target: '61669117',
      amountText: '100 manat · 320 ₺',
      time: '20:15',
      date: '06.12',
      createdAt: DateTime(2026, 12, 6, 20, 15),
      source: 'Dolandyryjy',
      urgent: true,
    ),
    PaymentItem(
      id: 'm-2',
      service: 'TM CELL TÖLEGLERI',
      target: '64759179',
      amountText: '200 manat · 615 ₺',
      time: '19:51',
      date: '05.12',
      createdAt: DateTime(2026, 12, 5, 19, 51),
      source: 'Müşderi',
      urgent: true,
    ),
    PaymentItem(
      id: 'm-7',
      service: 'WI-FI TÖLEGLERI',
      target: '12 · 234567',
      amountText: '100 manat · 340 ₺',
      time: '19:05',
      date: '03.12',
      createdAt: DateTime(2026, 12, 3, 19, 5),
      source: 'Müşderi',
    ),
    PaymentItem(
      id: 'm-8',
      service: 'BELET FİLM TÖLEGLERI',
      target: '64011952',
      amountText: '50 manat · 170 ₺',
      time: '17:30',
      date: '25.11',
      createdAt: DateTime(2026, 11, 25, 17, 30),
      source: 'Dolandyryjy',
      isPaidAndCompleted: true,
      completedAtTime: '17:38',
    ),
  ];

  final List<ChatMessageItem> chatMessages = [
    const ChatMessageItem(
      id: 'chat-1',
      customerPhone: '63418290',
      senderRole: 'customer',
      message: 'Salam, 50 manat TM Cell tölegi üçin ýazýaryn.',
      time: '01:05',
    ),
    const ChatMessageItem(
      id: 'chat-2',
      customerPhone: '63418290',
      senderRole: 'admin',
      message:
          'Salam! Tölegiňiz üçin IBAN: TR06 0006 2000 0050 0006 8977 73 (UMYTJAN BALTAYEV · Garanti).',
      time: '01:06',
    ),
  ];

  final TextEditingController _msgTargetCtrl =
      TextEditingController(text: '63418290');
  final TextEditingController _msgBodyCtrl = TextEditingController();

  @override
  void dispose() {
    _msgTargetCtrl.dispose();
    _msgBodyCtrl.dispose();
    super.dispose();
  }

  String _cleanWhatsappDigits(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9]'), '');

  String _buildWhatsappUrl(String summaryText) {
    final digits = _cleanWhatsappDigits(whatsappNumber);
    return 'https://wa.me/$digits?text=${Uri.encodeComponent(summaryText)}';
  }

  void _openWhatsappSummaryDialog(String summaryText) {
    final waUrl = _buildWhatsappUrl(summaryText);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '📲 WhatsApp Töleg / Çek Habary',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hat: $whatsappNumber',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.greenAccent),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF16223B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(summaryText, style: const TextStyle(fontSize: 12)),
              ),
              const SizedBox(height: 8),
              SelectableText(
                waUrl,
                style: const TextStyle(fontSize: 11, color: Colors.tealAccent),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Ýap'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: summaryText));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      'Özet mesaj göçürildi! $whatsappNumber WhatsApp hattına iberip bilersiňiz.'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Özet Mesajy Göçür'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              wpBildirimGonder(
                islem: "Ozet / Siparis",
                tutar: "Tutar / Paket",
                not: summaryText,
                gecseSuratIberilsin: summaryText.contains('Surat iberilsin'),
                telefon: whatsappNumber,
              );
            },
            icon: const Icon(Icons.chat, size: 16),
            label: const Text("WhatsApp ile Bildir"),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsappAlertButton(String summaryText) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF16A34A),
          foregroundColor: Colors.white,
        ),
        onPressed: () => _openWhatsappSummaryDialog(summaryText),
        icon: const Icon(Icons.send_to_mobile, size: 18),
        label: Text(
          'WhatsApp Özet Iber ($whatsappNumber)',
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  String _formatDateShort(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd.$mm';
  }

  String _formatTimeShort(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<PaymentItem> _getFilteredReportItems() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo = today.subtract(const Duration(days: 7));
    final monthStart = DateTime(now.year, now.month, 1);

    return manualPaymentList.where((item) {
      final d = item.createdAt;
      final itemDay = DateTime(d.year, d.month, d.day);

      bool matchesPeriod = true;
      switch (selectedReportFilter) {
        case 0:
          matchesPeriod = _isSameCalendarDay(itemDay, today);
          break;
        case 1:
          matchesPeriod = _isSameCalendarDay(itemDay, yesterday);
          break;
        case 2:
          matchesPeriod = !itemDay.isBefore(weekAgo);
          break;
        case 3:
          matchesPeriod = !itemDay.isBefore(monthStart);
          break;
        case 4:
          if (customReportDate != null) {
            matchesPeriod = _isSameCalendarDay(itemDay, customReportDate!);
          }
          break;
      }

      if (!matchesPeriod) return false;

      if (selectedStatusFilter == 1) return item.isPaidAndCompleted;
      if (selectedStatusFilter == 2) return !item.isPaidAndCompleted;
      return true;
    }).toList();
  }

  Future<void> _pickCustomReportDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: customReportDate ?? DateTime.now(),
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        selectedReportFilter = 4;
        customReportDate = picked;
      });
    }
  }

  PricePackage _calculateCustomManatPackage(ServiceItem service, double manat) {
    final validPkgs = service.packages
        .where((p) => p.manatValue != null && p.tlValue != null && p.manatValue! > 0)
        .toList();
    final manatStr =
        manat % 1 == 0 ? manat.toInt().toString() : manat.toStringAsFixed(1);

    if (validPkgs.isEmpty) {
      final fallbackTl = (manat * service.fallbackRate).round();
      return PricePackage(
        label: '$manatStr ${service.customUnitLabel}',
        priceTl: '$fallbackTl ₺',
        manatValue: manat,
        tlValue: fallbackTl.toDouble(),
      );
    }

    PricePackage closest = validPkgs.first;
    double bestDiff = (manat - closest.manatValue!).abs();
    for (final pkg in validPkgs) {
      final diff = (manat - pkg.manatValue!).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        closest = pkg;
      }
    }

    final unitRate = closest.tlValue! / closest.manatValue!;
    final calculatedTl = (manat * unitRate).round();

    return PricePackage(
      label: '$manatStr ${service.customUnitLabel}',
      priceTl: '$calculatedTl ₺',
      manatValue: manat,
      tlValue: calculatedTl.toDouble(),
    );
  }

  String _formatTargetNumber(
    ServiceItem service,
    String code,
    String rawInput,
  ) {
    final cleaned = rawInput.trim();
    if (!service.useLandlinePrefix) {
      return cleaned.isEmpty ? '61000000' : cleaned;
    }
    final cleanCode = code.trim();
    if (cleaned.isEmpty) {
      return cleanCode.isEmpty ? '12 · 234567' : '$cleanCode · 234567';
    }
    if (cleanCode.isEmpty || cleaned.startsWith(cleanCode)) {
      return cleaned;
    }
    return '$cleanCode · $cleaned';
  }

  void _copyText(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  void _deletePayment(PaymentItem item) {
    setState(() => manualPaymentList.removeWhere((p) => p.id == item.id));
  }

  void _showCustomerNoticeDialog() {
    if (soundEnabled) playNotificationSound();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '📢 Müşderi Duýduryşy',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        content: Text(activeAlertNotice, style: const TextStyle(fontSize: 14)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1EA8B8),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Düşünüm'),
          ),
        ],
      ),
    );
  }

  void _openAdminPinGate() {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '🔒 Dolandyryjy PIN Kody',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: pinCtrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'PIN kody giriň',
            filled: true,
            fillColor: const Color(0xFF16223B),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Ýap')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final entered = pinCtrl.text.trim();
              Navigator.pop(ctx);
              if (entered == adminPin) {
                _openAdminPanelDialog();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nädogry PIN kody')),
                );
              }
            },
            child: const Text('Gir'),
          ),
        ],
      ),
    );
  }

  void _openAdminPanelDialog() {
    final ibanCtrl = TextEditingController(text: ibanAccount);
    final holderCtrl = TextEditingController(text: accountHolder);
    final bankCtrl = TextEditingController(text: bankName);
    final waCtrl = TextEditingController(text: whatsappNumber);
    final alertCtrl = TextEditingController(text: activeAlertNotice);
    bool alertVisible = showAlertBanner;
    bool soundOn = soundEnabled;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF0E172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            '⚙️ Dolandyryjy Sazlamalary',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: bankCtrl, decoration: const InputDecoration(labelText: 'Bank')),
                TextField(controller: holderCtrl, decoration: const InputDecoration(labelText: 'Ad / Familiýa')),
                TextField(controller: ibanCtrl, decoration: const InputDecoration(labelText: 'IBAN')),
                TextField(controller: waCtrl, decoration: const InputDecoration(labelText: 'Kömek we Şikaýat WhatsApp')),
                TextField(controller: alertCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Müşderi duýduryşy')),
                SwitchListTile(
                  value: alertVisible,
                  onChanged: (v) => setDlg(() => alertVisible = v),
                  title: const Text('Duýduryşy görkez'),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  value: soundOn,
                  onChanged: (v) => setDlg(() => soundOn = v),
                  title: const Text('Bildirim we töleg sesleri'),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Ýatyr')),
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
                  showAlertBanner = alertVisible && activeAlertNotice.isNotEmpty;
                  soundEnabled = soundOn;
                });
                Navigator.pop(ctx);
              },
              child: const Text('Sakla'),
            ),
          ],
        ),
      ),
    );
  }

  void _sendChatMessage({String? overrideText, bool isReceipt = false}) {
    final phone =
        _msgTargetCtrl.text.trim().isEmpty ? 'Müşderi' : _msgTargetCtrl.text.trim();
    final rawText = (overrideText ?? _msgBodyCtrl.text).trim();
    if (rawText.isEmpty) return;

    final now = DateTime.now();
    final timeStr = _formatTimeShort(now);
    final summary =
        'TMCell Tölegler · ${isReceipt ? 'Çek/Dekuw/Surat Bildirimi' : 'Sohbet'}\n'
        'Belgi: $phone\n'
        'Wagt: ${_formatDateShort(now)} $timeStr\n'
        'Habar: $rawText';

    setState(() {
      chatMessages.add(
        ChatMessageItem(
          id: now.millisecondsSinceEpoch.toString(),
          customerPhone: phone,
          senderRole: composerRole,
          message: rawText,
          time: timeStr,
          isReceiptNotice: isReceipt,
        ),
      );
      latestWhatsappSummary = summary;
      if (overrideText == null) {
        _msgBodyCtrl.clear();
      }
    });

    if (soundEnabled) playNotificationSound();
  }

  Widget _buildAlertBanner() {
    if (!showAlertBanner || activeAlertNotice.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2D1E08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign, color: Colors.amber, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              activeAlertNotice,
              style: const TextStyle(fontSize: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankInfoCard({bool compact = false}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0B2436),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1B8A99)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance,
                  size: 16, color: Colors.tealAccent),
              const SizedBox(width: 6),
              Text(
                'Banka: ${bankName.trim().isEmpty ? 'Görkezilmedik' : bankName.trim()}',
                style: TextStyle(
                  fontSize: compact ? 12 : 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ad / Familiýa: $accountHolder',
                  style: TextStyle(
                    fontSize: compact ? 11 : 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Ad / Familiýa göçür',
                onPressed: () =>
                    _copyText(accountHolder, 'Ad / Familiýa göçürildi'),
                icon: const Icon(Icons.copy, size: 17, color: Colors.tealAccent),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'IBAN: $ibanAccount',
                  style: TextStyle(
                    fontSize: compact ? 11 : 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.tealAccent,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'IBAN göçür',
                onPressed: () => _copyText(ibanAccount, 'IBAN göçürildi'),
                icon: const Icon(Icons.copy, size: 17, color: Colors.tealAccent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openCreatePaymentSheet(ServiceItem service) {
    final targetCtrl = TextEditingController();
    final areaCodeCtrl = TextEditingController(text: '12');
    final customManatCtrl = TextEditingController(text: '5');
    final timeCtrl = TextEditingController(text: '00:00');
    int selectedPackageIndex = 0;
    int selectedRegionIndex = 0;
    String selectedSource = composerRole == 'admin' ? 'Dolandyryjy' : 'Müşderi';
    bool useCustomManat = false;
    bool urgent = false;
    bool sendPhoto = false;
    bool scheduled = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final parsedManat =
              double.tryParse(customManatCtrl.text.replaceAll(',', '.')) ?? 5;
          final currentPkg = useCustomManat && service.allowCustomManat
              ? _calculateCustomManatPackage(
                  service, parsedManat > 0 ? parsedManat : 5)
              : service.packages[selectedPackageIndex];

          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _buildBankInfoCard(compact: true),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('Çeşme: ', style: TextStyle(fontSize: 12)),
                      ChoiceChip(
                        label: const Text('Müşderi'),
                        selected: selectedSource == 'Müşderi',
                        onSelected: (_) =>
                            setSheet(() => selectedSource = 'Müşderi'),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('Dolandyryjy'),
                        selected: selectedSource == 'Dolandyryjy',
                        onSelected: (_) =>
                            setSheet(() => selectedSource = 'Dolandyryjy'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (service.useLandlinePrefix) ...[
                    SizedBox(
                      height: 115,
                      child: ListView.builder(
                        itemCount: _wifiCodes.length,
                        itemBuilder: (_, idx) {
                          final item = _wifiCodes[idx];
                          final active = selectedRegionIndex == idx &&
                              areaCodeCtrl.text.trim() == item.code;
                          return ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            tileColor: active
                                ? const Color(0xFF1EA8B8)
                                : const Color(0xFF16223B),
                            title: Text(
                              '${item.region} · ${item.place} (${item.code})',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onTap: () => setSheet(() {
                              selectedRegionIndex = idx;
                              areaCodeCtrl.text = item.code;
                            }),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SizedBox(
                          width: 95,
                          child: TextField(
                            controller: areaCodeCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheet(() {}),
                            decoration: const InputDecoration(labelText: 'Kod'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: targetCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheet(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Öý telefon belgisi'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Öý belgisi: ${_formatTargetNumber(service, areaCodeCtrl.text, targetCtrl.text)}',
                      style: const TextStyle(fontSize: 12, color: Colors.tealAccent),
                    ),
                  ] else ...[
                    TextField(
                      controller: targetCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Telefon / Hasap belgisi'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...List.generate(service.packages.length, (i) {
                        final pkg = service.packages[i];
                        final isSelected =
                            !useCustomManat && selectedPackageIndex == i;
                        return ChoiceChip(
                          label: Text('${pkg.label} = ${pkg.priceTl}'),
                          selected: isSelected,
                          onSelected: (_) => setSheet(() {
                            useCustomManat = false;
                            selectedPackageIndex = i;
                          }),
                        );
                      }),
                      if (service.allowCustomManat)
                        ChoiceChip(
                          label: Text('✏️ ${service.customUnitLabel} ýaz'),
                          selected: useCustomManat,
                          onSelected: (_) =>
                              setSheet(() => useCustomManat = true),
                        ),
                    ],
                  ),
                  if (useCustomManat && service.allowCustomManat) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customManatCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setSheet(() {}),
                      decoration: InputDecoration(labelText: service.customHintText),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Hasaplanan: ${currentPkg.label} = ${currentPkg.priceTl}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.tealAccent,
                      ),
                    ),
                  ],
                  CheckboxListTile(
                    value: urgent,
                    onChanged: (v) => setSheet(() => urgent = v ?? false),
                    title: const Text('🔥 Gyssagly'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  CheckboxListTile(
                    value: sendPhoto,
                    onChanged: (v) => setSheet(() => sendPhoto = v ?? false),
                    title: const Text('📷 Geçse surat iberilsin'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  CheckboxListTile(
                    value: scheduled,
                    onChanged: (v) => setSheet(() => scheduled = v ?? false),
                    title: const Text('⏰ Belli wagtda geçirilsin'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (scheduled)
                    TextField(
                      controller: timeCtrl,
                      decoration: const InputDecoration(labelText: 'Wagt (00:00)'),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('YZA'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            final now = DateTime.now();
                            final formattedTarget = _formatTargetNumber(
                              service,
                              areaCodeCtrl.text,
                              targetCtrl.text,
                            );
                            final amountFull =
                                '${currentPkg.label} · ${currentPkg.priceTl}';
                            final extraNotes = <String>[
                              'Belgi: $formattedTarget',
                              'Cesme: $selectedSource',
                              'Wagt: ${_formatDateShort(now)} ${_formatTimeShort(now)}',
                            ];
                            if (urgent) extraNotes.add('Gyssagly');
                            if (sendPhoto) extraNotes.add('Surat iberilsin');
                            if (scheduled) {
                              extraNotes.add('Sagat: ${timeCtrl.text.trim()}');
                            }

                            final summary =
                                'TMCell Tölegler · Täze İşlem\n'
                                'Hyzmat: ${service.title}\n'
                                'Belgi: $formattedTarget\n'
                                'Möçber: $amountFull\n'
                                'Çeşme: $selectedSource\n'
                                'Wagt: ${_formatDateShort(now)} ${_formatTimeShort(now)}'
                                '${urgent ? '\nGoşmaça: Gyssagly' : ''}'
                                '${sendPhoto ? '\nGoşmaça: Surat iberilsin' : ''}'
                                '${scheduled ? '\nSagat: ${timeCtrl.text.trim()}' : ''}';

                            setState(() {
                              manualPaymentList.insert(
                                0,
                                PaymentItem(
                                  id: now.millisecondsSinceEpoch.toString(),
                                  service: service.title.toUpperCase(),
                                  target: formattedTarget,
                                  amountText: amountFull,
                                  time: _formatTimeShort(now),
                                  date: _formatDateShort(now),
                                  createdAt: now,
                                  source: selectedSource,
                                  urgent: urgent,
                                  sendPhoto: sendPhoto,
                                  scheduledTime:
                                      scheduled ? timeCtrl.text.trim() : null,
                                ),
                              );
                              latestWhatsappSummary = summary;
                              selectedService = service;
                              currentTab = 1;
                            });
                            if (soundEnabled) playNotificationSound();
                            Navigator.pop(ctx);

                            await wpBildirimGonder(
                              islem: service.title,
                              tutar: amountFull,
                              not: extraNotes.join(' | '),
                              gecseSuratIberilsin: sendPhoto,
                              telefon: whatsappNumber,
                            );
                          },
                          child: Text('ÖŇE (${currentPkg.priceTl})'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _completePayment(PaymentItem item) {
    final now = DateTime.now();
    final doneTime = _formatTimeShort(now);
    setState(() {
      item.isPaidAndCompleted = true;
      item.completedAtTime = doneTime;
    });
    if (soundEnabled) playPaymentSuccessSound();

    final receiptText =
        'TMCell Tölegler · Makbuz / Tassyk\n'
        'Hyzmat: ${item.service}\n'
        'Belgi: ${item.target}\n'
        'Möçber: ${item.amountText}\n'
        'Ýagdaýy: Tamamlandy ($doneTime)\n'
        'Surat iberilsin: ${item.sendPhoto ? 'HAWA (Surat/Çek iberilýär)' : 'Ýok'}';

    _openWhatsappSummaryDialog(receiptText);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (currentTab == 0) {
      body = _buildTazeTolegView();
    } else if (currentTab == 2) {
      body = _buildSupportView();
    } else if (currentTab == 3) {
      body = _buildReceiptAndOrdersView();
    } else if (currentTab == 4) {
      body = _buildHasabatView();
    } else {
      body = _buildPaymentsView(selectedService ?? _services.first);
    }

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildHeader(String title, {bool showBack = false}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: () => setState(() => currentTab = 0),
              icon: const Icon(Icons.arrow_back),
            ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: () => _copyText(ibanAccount, 'IBAN göçürildi'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF0B2436),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1B8A99)),
              ),
              child: Text(
                '$bankName 📋',
                style: const TextStyle(fontSize: 11, color: Colors.tealAccent),
              ),
            ),
          ),
          IconButton(
            onPressed: _showCustomerNoticeDialog,
            icon: const Icon(Icons.notifications_active_outlined,
                size: 20, color: Colors.amber),
          ),
          IconButton(
            onPressed: _openAdminPinGate,
            icon: const Icon(Icons.lock_outline, size: 19, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildTazeTolegView() {
    final stat = _periodStats[selectedPeriodIndex];
    return Column(
      children: [
        _buildHeader('Täze töleg'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            children: [
              _buildAlertBanner(),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF101B32),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Soňky ${_periods[selectedPeriodIndex]}da TMCell ortaça geçiş wagty',
                      style: const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stat.avg} · ${stat.count}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: List.generate(_periods.length, (i) {
                        final selected = selectedPeriodIndex == i;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: ChoiceChip(
                              label: Text(_periods[i]),
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => selectedPeriodIndex = i),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ..._services.map(
                (item) => Card(
                  color: item.accentStart,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                    leading: Icon(item.icon, color: Colors.white),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      item.subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    onTap: () => _openCreatePaymentSheet(item),
                  ),
                ),
              ),
              Card(
                color: const Color(0xFF0E2920),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  leading: const Icon(Icons.chat, color: Colors.greenAccent),
                  title: Text(
                    'Sohbet · Kömek we Şikaýat: $whatsappNumber',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.greenAccent,
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios,
                      size: 14, color: Colors.greenAccent),
                  onTap: () => setState(() => currentTab = 2),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentsView(ServiceItem service) {
    final activeSummary = latestWhatsappSummary.isNotEmpty
        ? latestWhatsappSummary
        : 'TMCell Tölegler · ${service.title}\nBelgi: 63418290\nHat: $whatsappNumber';

    return Column(
      children: [
        _buildHeader(service.title, showBack: true),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              _buildAlertBanner(),
              _buildBankInfoCard(compact: true),
              const SizedBox(height: 8),
              _buildWhatsappAlertButton(activeSummary),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1EA8B8),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _openCreatePaymentSheet(service),
                icon: const Icon(Icons.add),
                label: Text('${service.title} täze töleg döret'),
              ),
              const SizedBox(height: 14),
              ...manualPaymentList.map((item) {
                final done = item.isPaidAndCompleted;
                final itemSummary =
                    'TMCell Tölegler · ${item.service}\n'
                    'Belgi: ${item.target}\n'
                    'Möçber: ${item.amountText}\n'
                    'Çeşme: ${item.source}\n'
                    'Wagt: ${item.date} ${item.time}'
                    '${item.sendPhoto ? '\nSurat iberilsin: HAWA' : ''}';
                return Card(
                  color: const Color(0xFF101B32),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      done ? Icons.check_circle : Icons.hourglass_bottom,
                      color: done ? Colors.tealAccent : Colors.amber,
                    ),
                    title: Text(
                      '${item.target} · ${done ? 'Tamamlandy' : 'Garaşylýar'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${item.service} · ${item.amountText}\n${item.detailSummary}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _openWhatsappSummaryDialog(itemSummary),
                          icon: const Icon(Icons.send_to_mobile,
                              color: Colors.greenAccent),
                        ),
                        if (!done)
                          IconButton(
                            onPressed: () => _completePayment(item),
                            icon: const Icon(Icons.done_all,
                                color: Colors.greenAccent),
                          ),
                        IconButton(
                          onPressed: () {
                            _msgTargetCtrl.text = item.target;
                            setState(() => currentTab = 2);
                          },
                          icon: const Icon(Icons.message_outlined,
                              color: Colors.tealAccent),
                        ),
                        IconButton(
                          onPressed: () => _deletePayment(item),
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptAndOrdersView() {
    final photoOrders = manualPaymentList.where((p) => p.sendPhoto).toList();
    return Column(
      children: [
        _buildHeader('Surat / Makbuz', showBack: true),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              _buildBankInfoCard(compact: true),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFF101B32),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📷 Surat / Çek / Dekuw Ibermek',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Müşderi töleg edenden soň çek/surat/dekuw belliklerini ugradyp, WhatsApp üsti bilen tassyklap biler.',
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          final noteText = _msgBodyCtrl.text.trim().isEmpty
                              ? 'IBAN hasabyna töleg edildi, çek/surat iberilýär.'
                              : 'Çek/Surat maglumaty: ${_msgBodyCtrl.text.trim()}';
                          _sendChatMessage(overrideText: noteText, isReceipt: true);
                          _openWhatsappSummaryDialog(
                            'TMCell Tölegler · Surat / Makbuz\n'
                            'Belgi: ${_msgTargetCtrl.text.trim()}\n'
                            'Habar: $noteText',
                          );
                        },
                        icon: const Icon(Icons.image),
                        label: const Text('Surat / Makbuz Habaryny Taýýarla'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Surat iberilsin bellenen tölegler',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (photoOrders.isEmpty)
                const Text(
                  'Henüz "Geçşe surat iberilsin" saýlanan ýazgy ýok.',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                )
              else
                ...photoOrders.map(
                  (item) => Card(
                    color: const Color(0xFF101B32),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.photo_camera,
                          color: Colors.tealAccent),
                      title: Text('${item.target} · ${item.amountText}'),
                      subtitle: Text(
                        '${item.service} · ${item.isPaidAndCompleted ? 'Tamamlandy' : 'Garaşylýar'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: IconButton(
                        onPressed: () => _completePayment(item),
                        icon: const Icon(Icons.done_all,
                            color: Colors.greenAccent),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSupportView() {
    final activeQuickList =
        composerRole == 'customer' ? _customerQuickPrompts : _adminQuickReplies;
    final cleanDigits = _cleanWhatsappDigits(whatsappNumber);
    final supportSummary = latestWhatsappSummary.isNotEmpty
        ? latestWhatsappSummary
        : 'TMCell Tölegler · Çek/Dekuw Bildirimi\n'
            'Belgi: ${_msgTargetCtrl.text.trim()}\n'
            'Habar: ${_msgBodyCtrl.text.trim().isEmpty ? 'IBAN hasabyna töleg etdim, çek/dekuwuny iberdim.' : _msgBodyCtrl.text.trim()}';

    return Column(
      children: [
        _buildHeader('Sohbet', showBack: true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF101B32),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.greenAccent.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.support_agent,
                        color: Colors.greenAccent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kömek we Şikaýat WhatsApp: $whatsappNumber\nhttps://wa.me/$cleanDigits',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.greenAccent),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _copyText(
                          whatsappNumber, 'WhatsApp belgisi göçürildi'),
                      icon: const Icon(Icons.copy,
                          size: 18, color: Colors.greenAccent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _buildWhatsappAlertButton(supportSummary),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('🙋 Müşderi'),
                      selected: composerRole == 'customer',
                      onSelected: (_) =>
                          setState(() => composerRole = 'customer'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('🧑‍💼 Siz'),
                      selected: composerRole == 'admin',
                      onSelected: (_) => setState(() => composerRole = 'admin'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: chatMessages.length,
            itemBuilder: (_, i) {
              final m = chatMessages[i];
              final isCustomer = m.senderRole == 'customer';
              return Align(
                alignment:
                    isCustomer ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  constraints: const BoxConstraints(maxWidth: 300),
                  decoration: BoxDecoration(
                    color: m.isReceiptNotice
                        ? const Color(0xFF1A3A2A)
                        : (isCustomer
                            ? const Color(0xFF16223B)
                            : const Color(0xFF0F382B)),
                    borderRadius: BorderRadius.circular(14),
                    border: m.isReceiptNotice
                        ? Border.all(color: Colors.tealAccent)
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${isCustomer ? 'Müşderi' : 'Siz'} · ${m.customerPhone} (${m.time})',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isCustomer
                              ? Colors.lightBlueAccent
                              : Colors.greenAccent,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        m.isReceiptNotice ? '🧾 ${m.message}' : m.message,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          color: const Color(0xFF101B32),
          child: Column(
            children: [
              TextField(
                controller: _msgTargetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Müşderi belgisi',
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: const Text(
                          '🧾 Çek/Dekuw iberdim',
                          style: TextStyle(fontSize: 11),
                        ),
                        onPressed: () {
                          final custom = _msgBodyCtrl.text.trim();
                          final note = custom.isEmpty
                              ? 'IBAN hasabyna töleg etdim, çek/dekuwuny iberdim.'
                              : 'Çek/Dekuw maglumaty: $custom';
                          _msgBodyCtrl.clear();
                          _sendChatMessage(overrideText: note, isReceipt: true);
                        },
                      ),
                    ),
                    ...activeQuickList.map(
                      (tpl) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          label: Text(tpl,
                              style: const TextStyle(fontSize: 11)),
                          onPressed: () => _msgBodyCtrl.text = tpl,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgBodyCtrl,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Habar ýa-da çek/dekuw kody...',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _sendChatMessage(),
                    icon: const Icon(Icons.send, color: Colors.greenAccent),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHasabatView() {
    final filteredItems = _getFilteredReportItems();
    final completedCount =
        filteredItems.where((p) => p.isPaidAndCompleted).length;
    final pendingCount = filteredItems.length - completedCount;

    final periodLabel = selectedReportFilter == 4 && customReportDate != null
        ? 'Sene: ${_formatDateShort(customReportDate!)}.${customReportDate!.year}'
        : _reportFilters[selectedReportFilter];

    return Column(
      children: [
        _buildHeader('Hasabat'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_reportFilters.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(_reportFilters[i]),
                        selected: selectedReportFilter == i,
                        onSelected: (_) {
                          if (i == 4) {
                            _pickCustomReportDate();
                          } else {
                            setState(() => selectedReportFilter = i);
                          }
                        },
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_statusFilters.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(_statusFilters[i]),
                        selected: selectedStatusFilter == i,
                        onSelected: (_) =>
                            setState(() => selectedStatusFilter = i),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFF101B32),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$periodLabel · ${_statusFilters[selectedStatusFilter]}',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.tealAccent),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Jemi: ${filteredItems.length} · Tamamlanan: $completedCount · Garaşýan: $pendingCount',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const Divider(height: 20),
                      if (filteredItems.isEmpty)
                        const Text(
                          'Saýlanan şertlere laýyk ýazgy tapylmady.',
                          style: TextStyle(color: Colors.white60),
                        )
                      else
                        ...filteredItems.map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              '${p.target} (${p.amountText}) — ${p.isPaidAndCompleted ? 'Tamamlandy' : 'Garaşylýar'}\n${p.detailSummary}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return BottomAppBar(
      color: const Color(0xFF101B33),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            onPressed: () => setState(() => currentTab = 0),
            icon: Icon(Icons.add_circle,
                color: currentTab == 0 ? Colors.tealAccent : Colors.white54),
          ),
          IconButton(
            onPressed: () => setState(() => currentTab = 1),
            icon: Icon(Icons.menu,
                color: currentTab == 1 ? Colors.tealAccent : Colors.white54),
          ),
          IconButton(
            onPressed: () => setState(() => currentTab = 2),
            icon: Icon(Icons.chat_bubble,
                color: currentTab == 2 ? Colors.greenAccent : Colors.white54),
          ),
          IconButton(
            onPressed: () => setState(() => currentTab = 3),
            icon: Icon(Icons.shopping_bag,
                color: currentTab == 3 ? Colors.orangeAccent : Colors.white54),
          ),
          IconButton(
            onPressed: () => setState(() => currentTab = 4),
            icon: Icon(Icons.receipt_long,
                color: currentTab == 4 ? Colors.tealAccent : Colors.white54),
          ),
        ],
      ),
    );
  }
}

