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
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
          surface: const Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 1,
          backgroundColor: Color(0xFFF8FAFC),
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
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0284C7),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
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

  List<TransactionItem> get _filteredItems {
    return _items.where((item) {
      final matchesType = _filterType == 'all' || item.type == _filterType;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.notes.toLowerCase().contains(q);
      return matchesType && matchesSearch;
    }).toList();
  }

  double get _totalIncome => _filteredItems
      .where((e) => e.type == 'income')
      .fold(0.0, (sum, e) => sum + e.amount);

  double get _totalExpense => _filteredItems
      .where((e) => e.type == 'expense')
      .fold(0.0, (sum, e) => sum + e.amount);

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

  String _formatMoney(double value) {
    final formatted = NumberFormat("#,##0.##", "en_US").format(value.abs());
    return value < 0 ? "-$formatted" : formatted;
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color accentColor,
    required Color badgeBg,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: accentColor),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: accentColor,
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Color(0xFF0F766E),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مصروفاتي',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'إدارة مريحة وواضحة لميزانيتك',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'حول النظام',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'تصدير Excel حقيقي (.xlsx)',
            onPressed: _exportRealExcel,
            icon: const Icon(Icons.table_chart_outlined),
          ),
          IconButton(
            tooltip: 'تصدير PDF',
            onPressed: _exportPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          _buildStatCard(
                            title: 'الدخل',
                            value: _formatMoney(_totalIncome),
                            icon: Icons.south_west_rounded,
                            accentColor: const Color(0xFF059669),
                            badgeBg: const Color(0xFFD1FAE5),
                          ),
                          const SizedBox(width: 10),
                          _buildStatCard(
                            title: 'الخرج',
                            value: _formatMoney(_totalExpense),
                            icon: Icons.north_east_rounded,
                            accentColor: const Color(0xFFDC2626),
                            badgeBg: const Color(0xFFFEE2E2),
                          ),
                          const SizedBox(width: 10),
                          _buildStatCard(
                            title: 'الصافي',
                            value: (net < 0 ? '-' : '') + _formatMoney(net),
                            icon: Icons.account_balance_rounded,
                            accentColor: net >= 0
                                ? const Color(0xFF0F766E)
                                : const Color(0xFFD97706),
                            badgeBg: net >= 0
                                ? const Color(0xFFCCFBF1)
                                : const Color(0xFFFEF3C7),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.receipt_long_rounded, color: Color(0xFF0F766E), size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'العمليات المعروضة: ${_filteredItems.length}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            Text(
                              'تصدير فوري متاح',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_filteredItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F766E).withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.wallet_outlined,
                              size: 42,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'لا توجد عمليات مطابقة حالياً',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'أضف دخلاً أو مصروفاً جديداً أو راجع خيارات التصفية والتصدير من شريط الأعلى.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: _filteredItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          title: Text(
                            item.toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
