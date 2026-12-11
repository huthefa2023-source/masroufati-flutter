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

  @override
  Widget build(BuildContext context) {
    final net = _totalIncome - _totalExpense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مصروفاتي'),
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
          ],
        actions: [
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: const Text('عملية جديدة'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _summaryCard('الدخل', _totalIncome, Colors.green),
                const SizedBox(width: 8),
                _summaryCard('الخرج', _totalExpense, Colors.red),
                const SizedBox(width: 8),
                _summaryCard('الصافي', net, const Color(0xFF0284C7)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'بحث في العمليات...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'all', label: Text('الكل')),
                ButtonSegment(value: 'income', label: Text('الدخل')),
                ButtonSegment(value: 'expense', label: Text('الخرج')),
              ],
              selected: {_filterType},
              onSelectionChanged: (v) => setState(() => _filterType = v.first),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _filteredItems.isEmpty
                ? const Center(child: Text('لا توجد عمليات مسجلة بعد'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 84, left: 12, right: 12),
                    itemCount: _filteredItems.length,
                    itemBuilder: (ctx, idx) {
                      final item = _filteredItems[idx];
                      final isInc = item.type == 'income';
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isInc
                                ? Colors.green.withOpacity(0.12)
                                : Colors.red.withOpacity(0.12),
                            child: Icon(
                              isInc ? Icons.arrow_downward : Icons.arrow_upward,
                              color: isInc ? Colors.green : Colors.red,
                            ),
                          ),
                          title: Text(
                            item.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('${item.category} • ${item.date}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${isInc ? '+' : '-'}${_numFmt.format(item.amount)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isInc ? Colors.green : Colors.red,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 20),
                                onPressed: () {
                                  setState(() => _items.removeAt(idx));
                                  _saveData();
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 4),
            Text(
              _numFmt.format(value),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
