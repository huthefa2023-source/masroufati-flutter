import 'package:masroufati_flutter/screens/about_screen.dart';
import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart' as xls;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MasroufatiApp());
}

class MasroufatiApp extends StatelessWidget {
  const MasroufatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مصروفاتي',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2B8A78),
          brightness: Brightness.light,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: Color(0xFF2B8A78),
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeScreen(),
    );
  }
}

class TransactionItem {
  final String id;
  final String type;
  final String title;
  final String category;
  final double amount;
  final String date;
  final String notes;

  TransactionItem({
    required this.id,
    required this.type,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'title': title,
        'category': category,
        'amount': amount,
        'date': date,
        'notes': notes,
      };

  factory TransactionItem.fromJson(Map<String, dynamic> json) => TransactionItem(
        id: json['id'] ?? '',
        type: json['type'] ?? 'expense',
        title: json['title'] ?? '',
        category: json['category'] ?? 'أخرى',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        date: json['date'] ?? '',
        notes: json['notes'] ?? '',
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<TransactionItem> _items = [];
  String _filterType = 'all';
  String _searchQuery = '';
  final _numFmt = NumberFormat('#,##0.##', 'en_US');

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('masroufati_items_v1');
    if (raw != null) {
      final list = (jsonDecode(raw) as List)
          .map((e) => TransactionItem.fromJson(e))
          .toList();
      setState(() => _items = list);
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'masroufati_items_v1',
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
  }

  

  

  

  void _showAddDialog() {
    String type = 'expense';
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String category = 'مصاريف يومية';
    String dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final categories = [
      'مصاريف يومية',
      'طعام ومشروبات',
      'مواصلات',
      'فواتير واتصالات',
      'راتب / دخل',
      'أخرى',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            right: 20,
            left: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إضافة عملية جديدة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('خرج / مصروف')),
                    ButtonSegment(value: 'income', label: Text('دخل / إيراد')),
                  ],
                  selected: {type},
                  onSelectionChanged: (v) => setModalState(() => type = v.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'البيان / الوصف',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'المبلغ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(
                    labelText: 'التصنيف',
                    border: OutlineInputBorder(),
                  ),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setModalState(() => category = v ?? category),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                    if (title.isEmpty || amount <= 0) return;

                    setState(() {
                      _items.insert(
                        0,
                        TransactionItem(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          type: type,
                          title: title,
                          category: category,
                          amount: amount,
                          date: dateStr,
                          notes: notesCtrl.text.trim(),
                        ),
                      );
                    });
                    _saveData();
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('حفظ العملية'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _exportRealExcel() async {
    if (_filteredItems.isEmpty) return;

    final workbook = xls.Excel.createExcel();
    final sheet = workbook['تقرير_مصروفاتي'];
    workbook.delete('Sheet1');
    sheet.isRTL = true;

    sheet.appendRow([
      xls.TextCellValue('#'),
      xls.TextCellValue('النوع'),
      xls.TextCellValue('البيان'),
      xls.TextCellValue('التصنيف'),
      xls.TextCellValue('المبلغ'),
      xls.TextCellValue('التاريخ'),
      xls.TextCellValue('الملاحظات'),
    ]);

    for (int i = 0; i < _filteredItems.length; i++) {
      final item = _filteredItems[i];
      sheet.appendRow([
        xls.IntCellValue(i + 1),
        xls.TextCellValue(item.type == 'income' ? 'دخل' : 'خرج'),
        xls.TextCellValue(item.title),
        xls.TextCellValue(item.category),
        xls.DoubleCellValue(item.amount),
        xls.TextCellValue(item.date),
        xls.TextCellValue(item.notes.isEmpty ? '-' : item.notes),
      ]);
    }

    sheet.appendRow([]);
    sheet.appendRow([
      xls.TextCellValue('إجمالي الدخل'),
      xls.DoubleCellValue(_totalIncome),
      xls.TextCellValue('إجمالي الخرج'),
      xls.DoubleCellValue(_totalExpense),
      xls.TextCellValue('الصافي'),
      xls.DoubleCellValue(_totalIncome - _totalExpense),
    ]);

    final bytes = workbook.save();
    if (bytes == null) return;

    final dir = await getTemporaryDirectory();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final file = File('${dir.path}/masroufati-report-$today.xlsx');
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles([XFile(file.path)], text: 'تقرير مصروفاتي Excel');
  }

  Future<void> _exportPdf() async {
    if (_filteredItems.isEmpty) return;

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Masroufati Report - ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
                style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Income: ${_numFmt.format(_totalIncome)} | Expense: ${_numFmt.format(_totalExpense)} | Net: ${_numFmt.format(_totalIncome - _totalExpense)}',
              ),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                headers: ['#', 'Type', 'Title', 'Category', 'Amount', 'Date'],
                data: List.generate(_filteredItems.length, (i) {
                  final item = _filteredItems[i];
                  return [
                    '${i + 1}',
                    item.type,
                    item.title,
                    item.category,
                    _numFmt.format(item.amount),
                    item.date,
                  ];
                }),
              ),
            ],
          );
        },
      ),
    );

    final dir = await getTemporaryDirectory();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final file = File('${dir.path}/masroufati-report-$today.pdf');
    await file.writeAsBytes(await doc.save(), flush: true);

    await Share.shareXFiles([XFile(file.path)], text: 'تقرير مصروفاتي PDF');
  }

  int _bannerIndex = 0;
  int _navIndex = 0; // 0: الرئيسية، 1: الدخل، 2: الخرج
  final List<Map<String, dynamic>> _entries = [];

  double get _totalIncome {
    double sum = 0;
    for (final e in _entries) {
      if (e["type"] == "income") {
        sum += (e["amount"] as num?)?.toDouble() ?? 0;
      }
    }
    return sum;
  }

  double get _totalExpense {
    double sum = 0;
    for (final e in _entries) {
      if (e["type"] == "expense") {
        sum += (e["amount"] as num?)?.toDouble() ?? 0;
      }
    }
    return sum;
  }

  List> get _filteredItems {
    if (_navIndex == 1) {
      return _entries.where((e) => e["type"] == "income").toList();
    }
    if (_navIndex == 2) {
      return _entries.where((e) => e["type"] == "expense").toList();
    }
    return _entries;
  }

  String _fmtNum(double v) {
    final s = NumberFormat("#,##0.##", "en_US").format(v.abs());
    return v < 0 ? "-$s" : s;
  }

  void _openAddEntrySheet({String initialType = "expense"}) {
    String selectedType = initialType;
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "إضافة عملية جديدة",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: "expense",
                        label: Text("خرج"),
                        icon: Icon(Icons.north_east_rounded),
                      ),
                      ButtonSegment(
                        value: "income",
                        label: Text("دخل"),
                        icon: Icon(Icons.south_west_rounded),
                      ),
                    ],
                    selected: {selectedType},
                    onSelectionChanged: (val) {
                      setModalState(() => selectedType = val.first);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: "المبلغ",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: "البيان / الوصف",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2B8A78),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                      if (amount <= 0) return;
                      final desc = titleCtrl.text.trim().isEmpty
                          ? (selectedType == "income" ? "إيراد جديد" : "مصروف جديد")
                          : titleCtrl.text.trim();
                      setState(() {
                        _entries.insert(0, {
                          "title": desc,
                          "amount": amount,
                          "type": selectedType,
                          "date": DateFormat("yyyy-MM-dd").format(DateTime.now()),
                        });
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text(
                      "حفظ العملية",
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMiniSummaryTile({
    required String label,
    required String amount,
    required Color color,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 152,
        margin: const EdgeInsets.only(left: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(icon, size: 18, color: color),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ],
            ),
            Text(
              amount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final net = _totalIncome - _totalExpense;
    final screenTitles = ["الرئيسية", "شاشة الدخل", "شاشة الخرج"];
    final currentList = _filteredItems;

    final banners = [
      (
        "صافي رصيدك الحالي",
        (net < 0 ? "-" : "") + _fmtNum(net),
        "الدخل: \${_fmtNum(_totalIncome)}  •  الخرج: \${_fmtNum(_totalExpense)}",
        Icons.account_balance_wallet_rounded,
      ),
      (
        screenTitles[_navIndex],
        "\${currentList.length} عملية",
        _navIndex == 1
            ? "استعراض وإضافة جميع عمليات الدخل"
            : _navIndex == 2
                ? "استعراض وإضافة جميع عمليات الخرج"
                : "نظرة شاملة على ميزانيتك وتقاريرك",
        Icons.analytics_outlined,
      ),
      (
        "إدارة مالية هادئة",
        "مصروفاتي",
        "صدّر كشوفاتك بصيغة Excel أو PDF وشاركها بسهولة",
        Icons.verified_user_outlined,
      ),
    ];

    final activeBanner = banners[_bannerIndex % banners.length];

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF2B8A78),
        foregroundColor: Colors.white,
        onPressed: () => _openAddEntrySheet(
          initialType: _navIndex == 1 ? "income" : "expense",
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(
          _navIndex == 1
              ? "إضافة دخل"
              : _navIndex == 2
                  ? "إضافة خرج"
                  : "إضافة عملية",
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF2B8A78).withValues(alpha: 0.14),
        onDestinationSelected: (idx) {
          setState(() => _navIndex = idx);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF2B8A78)),
            label: "الرئيسية",
          ),
          NavigationDestination(
            icon: Icon(Icons.south_west_rounded),
            selectedIcon: Icon(Icons.south_west_rounded, color: Color(0xFF059669)),
            label: "الدخل",
          ),
          NavigationDestination(
            icon: Icon(Icons.north_east_rounded),
            selectedIcon: Icon(Icons.north_east_rounded, color: Color(0xFFDC2626)),
            label: "الخرج",
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => setState(() {}),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  18,
                  MediaQuery.of(context).padding.top + 14,
                  18,
                  24,
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFF2B8A78),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                                );
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF2B8A78),
                              ),
                              icon: const Icon(Icons.info_outline_rounded),
                              tooltip: "حول النظام",
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              onPressed: _exportRealExcel,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white.withValues(alpha: 0.16),
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.table_chart_outlined),
                              tooltip: "تصدير Excel حقيقي (.xlsx)",
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              onPressed: _exportPdf,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white.withValues(alpha: 0.16),
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.picture_as_pdf_outlined),
                              tooltip: "تصدير PDF",
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              "مصروفاتي",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              screenTitles[_navIndex],
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      "مرحباً بك،",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "\${screenTitles[_navIndex]} 👋",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "ميزانيتك أولويتنا — كيف يمكننا تنظيم مصروفاتك اليوم؟",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _bannerIndex = (_bannerIndex + 1) % banners.length;
                        });
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Color(0xFF2B8A78),
                              Color(0xFF1F6B5D),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2B8A78).withValues(alpha: 0.22),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeBanner.$1,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    activeBanner.$2,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    activeBanner.$3,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Icon(
                                activeBanner.$4,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(banners.length, (i) {
                        final selected = i == (_bannerIndex % banners.length);
                        return GestureDetector(
                          onTap: () => setState(() => _bannerIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: selected ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFF2B8A78)
                                  : const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "\${screenTitles[_navIndex]} • ملخص مصروفاتي",
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _navIndex = 0),
                      child: const Text(
                        "عرض الكل",
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2B8A78),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: SizedBox(
                height: 108,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildMiniSummaryTile(
                      label: "الدخل",
                      amount: _fmtNum(_totalIncome),
                      color: const Color(0xFF059669),
                      icon: Icons.south_west_rounded,
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                    _buildMiniSummaryTile(
                      label: "الخرج",
                      amount: _fmtNum(_totalExpense),
                      color: const Color(0xFFDC2626),
                      icon: Icons.north_east_rounded,
                      onTap: () => setState(() => _navIndex = 2),
                    ),
                    _buildMiniSummaryTile(
                      label: "الصافي",
                      amount: (net < 0 ? "-" : "") + _fmtNum(net),
                      color: const Color(0xFF2B8A78),
                      icon: Icons.account_balance_rounded,
                      onTap: () => setState(() => _navIndex = 0),
                    ),
                  ],
                ),
              ),
            ),

            if (currentList.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 88),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: const Color(0xFF2B8A78).withValues(alpha: 0.1),
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          size: 30,
                          color: Color(0xFF2B8A78),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _navIndex == 1
                            ? "لا توجد عمليات دخل مسجلة حالياً"
                            : _navIndex == 2
                                ? "لا توجد عمليات خرج مسجلة حالياً"
                                : "لا توجد عمليات مسجلة حالياً",
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "اضغط على زر الإضافة بالأسفل لتسجيل عملية جديدة.",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                sliver: SliverList.separated(
                  itemCount: currentList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = currentList[index];
                    final isIncome = item["type"] == "income";
                    final color = isIncome ? const Color(0xFF059669) : const Color(0xFFDC2626);
                    final amt = ((item["amount"] as num?)?.toDouble() ?? 0);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: color.withValues(alpha: 0.12),
                            child: Icon(
                              isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
                              color: color,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (item["title"] ?? "").toString(),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  (item["date"] ?? "").toString(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            (isIncome ? "+" : "-") + _fmtNum(amt),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode.toLowerCase() == 'en';

    return Directionality(
      textDirection: isEn ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: const Color(0xFF2B8A78),
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            isEn ? 'About System' : 'حول النظام',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF2B8A78), Color(0xFF1F6B5D)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isEn ? 'Masroufati' : 'مصروفاتي',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isEn
                        ? 'Developed by Engineer Huthefa Al-Yousfi'
                        : 'أنشئ هذا التطبيق المهندس حذيفة اليوسفي',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isEn
                        ? 'Arabic & English ready with full multi-language support'
                        : 'باللغة العربية والإنجليزية مع دعم التطبيق بكل اللغات',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'العربية',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2B8A78),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'أنشئ هذا التطبيق المهندس حذيفة اليوسفي',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'تطبيق إدارة الدخل والمصروفات وتصدير التقارير بصيغتي Excel وPDF، مع دعم التطبيق بكل اللغات.',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF4B5563),
                      height: 1.45,
                    ),
                  ),
                  Divider(height: 24),
                  Text(
                    'English',
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2B8A78),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Developed by Engineer Huthefa Al-Yousfi',
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Income and expense management app with Excel and PDF export, supporting all languages across the app.',
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF4B5563),
                      height: 1.45,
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
