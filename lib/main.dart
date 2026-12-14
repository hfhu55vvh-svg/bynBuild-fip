import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const LivestockCalculatorApp());
}

enum ProjectType { poultry, cattle, goatsSheep }

extension ProjectTypeExtension on ProjectType {
  String get labelAr {
    switch (this) {
      case ProjectType.poultry:
        return 'دواجن';
      case ProjectType.cattle:
        return 'عجول';
      case ProjectType.goatsSheep:
        return 'ماعز وأغنام';
    }
  }

  String get unitLabelAr {
    switch (this) {
      case ProjectType.poultry:
        return 'كتكوت / طائر';
      case ProjectType.cattle:
        return 'عجل';
      case ProjectType.goatsSheep:
        return 'رأس (ماعز/خروف)';
    }
  }

  IconData get icon {
    switch (this) {
      case ProjectType.poultry:
        return Icons.egg_alt_outlined;
      case ProjectType.cattle:
        return Icons.pets_outlined;
      case ProjectType.goatsSheep:
        return Icons.agriculture_outlined;
    }
  }
}

class CalculationRecord {
  final String id;
  final String title;
  final ProjectType projectType;
  final double unitBuyPrice;
  final int count;
  final double feedCareCostPerUnit;
  final double extraCosts;
  final double unitSellPrice;
  final int cycleDays;
  final double netProfit;
  final double roiPercent;
  final double breakEvenUnits;
  final double paybackMonths;
  final double paybackYears;
  final String createdAt;

  CalculationRecord({
    required this.id,
    required this.title,
    required this.projectType,
    required this.unitBuyPrice,
    required this.count,
    required this.feedCareCostPerUnit,
    required this.extraCosts,
    required this.unitSellPrice,
    required this.cycleDays,
    required this.netProfit,
    required this.roiPercent,
    required this.breakEvenUnits,
    required this.paybackMonths,
    required this.paybackYears,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'projectType': projectType.index,
        'unitBuyPrice': unitBuyPrice,
        'count': count,
        'feedCareCostPerUnit': feedCareCostPerUnit,
        'extraCosts': extraCosts,
        'unitSellPrice': unitSellPrice,
        'cycleDays': cycleDays,
        'netProfit': netProfit,
        'roiPercent': roiPercent,
        'breakEvenUnits': breakEvenUnits,
        'paybackMonths': paybackMonths,
        'paybackYears': paybackYears,
        'createdAt': createdAt,
      };

  factory CalculationRecord.fromJson(Map<String, dynamic> json) {
    final typeIndex = (json['projectType'] as int?) ?? 0;
    return CalculationRecord(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      projectType: ProjectType.values[typeIndex.clamp(0, ProjectType.values.length - 1)],
      unitBuyPrice: (json['unitBuyPrice'] as num?)?.toDouble() ?? 0,
      count: (json['count'] as int?) ?? 0,
      feedCareCostPerUnit: (json['feedCareCostPerUnit'] as num?)?.toDouble() ?? 0,
      extraCosts: (json['extraCosts'] as num?)?.toDouble() ?? 0,
      unitSellPrice: (json['unitSellPrice'] as num?)?.toDouble() ?? 0,
      cycleDays: (json['cycleDays'] as int?) ?? 1,
      netProfit: (json['netProfit'] as num?)?.toDouble() ?? 0,
      roiPercent: (json['roiPercent'] as num?)?.toDouble() ?? 0,
      breakEvenUnits: (json['breakEvenUnits'] as num?)?.toDouble() ?? 0,
      paybackMonths: (json['paybackMonths'] as num?)?.toDouble() ?? 0,
      paybackYears: (json['paybackYears'] as num?)?.toDouble() ?? 0,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }
}

class LivestockCalculatorApp extends StatelessWidget {
  const LivestockCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'حاسبة استثمار الثروة الحيوانية',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1B5E20),
        brightness: Brightness.light,
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const CalculatorHomeScreen(),
    );
  }
}

class CalculatorHomeScreen extends StatefulWidget {
  const CalculatorHomeScreen({super.key});

  @override
  State<CalculatorHomeScreen> createState() => _CalculatorHomeScreenState();
}

class _CalculatorHomeScreenState extends State<CalculatorHomeScreen> {
  final _formKey = GlobalKey<FormState>();

  ProjectType _selectedType = ProjectType.poultry;
  final _titleController = TextEditingController();
  final _unitBuyController = TextEditingController();
  final _countController = TextEditingController();
  final _feedCareController = TextEditingController();
  final _extraCostController = TextEditingController();
  final _unitSellController = TextEditingController();
  final _cycleDaysController = TextEditingController();

  CalculationRecord? _currentResult;
  List<CalculationRecord> _savedRecords = [];
  bool _isLoadingHistory = true;
  String? _errorMessage;

  static const String _storageKey = 'saved_livestock_calculations_v1';

  @override
  void initState() {
    super.initState();
    _loadSavedRecords();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _unitBuyController.dispose();
    _countController.dispose();
    _feedCareController.dispose();
    _extraCostController.dispose();
    _unitSellController.dispose();
    _cycleDaysController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedRecords() async {
    setState(() {
      _isLoadingHistory = true;
      _errorMessage = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList(_storageKey) ?? [];
      final loaded = <CalculationRecord>[];
      for (final item in rawList) {
        final decoded = jsonDecode(item) as Map<String, dynamic>;
        loaded.add(CalculationRecord.fromJson(decoded));
      }
      if (!mounted) return;
      setState(() {
        _savedRecords = loaded;
        _isLoadingHistory = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر تحميل الحسابات المحفوظة.';
        _isLoadingHistory = false;
      });
    }
  }

  Future<void> _persistRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = _savedRecords.map((r) => jsonEncode(r.toJson())).toList();
      await prefs.setStringList(_storageKey, encoded);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حدث خطأ أثناء حفظ البيانات محليًا.')),
      );
    }
  }

  double? _parsePositiveDouble(String input, {bool allowZero = false}) {
    final normalized = input.trim().replaceAll(',', '.');
    final value = double.tryParse(normalized);
    if (value == null || value.isNaN || value.isInfinite) return null;
    if (allowZero ? value < 0 : value <= 0) return null;
    return value;
  }

  int? _parsePositiveInt(String input) {
    final normalized = input.trim();
    final value = int.tryParse(normalized);
    if (value == null || value <= 0) return null;
    return value;
  }

  void _calculate() {
    setState(() {
      _errorMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final unitBuy = _parsePositiveDouble(_unitBuyController.text, allowZero: true);
    final count = _parsePositiveInt(_countController.text);
    final feedCare = _parsePositiveDouble(_feedCareController.text, allowZero: true);
    final extraCost = _parsePositiveDouble(_extraCostController.text, allowZero: true);
    final unitSell = _parsePositiveDouble(_unitSellController.text, allowZero: true);
    final cycleDays = _parsePositiveInt(_cycleDaysController.text);

    if (unitBuy == null ||
        count == null ||
        feedCare == null ||
        extraCost == null ||
        unitSell == null ||
        cycleDays == null) {
      setState(() {
        _errorMessage = 'يرجى إدخال أرقام صحيحة وموجبة في جميع الحقول المطلوبة.';
      });
      return;
    }

    final totalCapital = (unitBuy * count) + (feedCare * count) + extraCost;
    final totalRevenue = unitSell * count;
    final netProfit = totalRevenue - totalCapital;

    final roiPercent = totalCapital > 0 ? (netProfit / totalCapital) * 100 : 0.0;

    final variableCostPerUnit = unitBuy + feedCare;
    final contributionMarginPerUnit = unitSell - variableCostPerUnit;
    final breakEvenUnits =
        contributionMarginPerUnit > 0 ? (extraCost / contributionMarginPerUnit) : double.infinity;

    final double paybackMonths;
    final double paybackYears;
    if (netProfit > 0) {
      final cycleMonths = cycleDays / 30.0;
      final profitPerMonth = netProfit / cycleMonths;
      paybackMonths = profitPerMonth > 0 ? (totalCapital / profitPerMonth) : double.infinity;
      paybackYears = paybackMonths / 12.0;
    } else {
      paybackMonths = double.infinity;
      paybackYears = double.infinity;
    }

    final titleText = _titleController.text.trim().isEmpty
        ? 'دراسة ${_selectedType.labelAr} ($count ${_selectedType.unitLabelAr})'
        : _titleController.text.trim();

    final now = DateTime.now();
    final dateFormatted =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    setState(() {
      _currentResult = CalculationRecord(
        id: now.microsecondsSinceEpoch.toString(),
        title: titleText,
        projectType: _selectedType,
        unitBuyPrice: unitBuy,
        count: count,
        feedCareCostPerUnit: feedCare,
        extraCosts: extraCost,
        unitSellPrice: unitSell,
        cycleDays: cycleDays,
        netProfit: netProfit,
        roiPercent: roiPercent,
        breakEvenUnits: breakEvenUnits,
        paybackMonths: paybackMonths,
        paybackYears: paybackYears,
        createdAt: dateFormatted,
      );
    });
  }

  Future<void> _saveCurrentResult() async {
    final result = _currentResult;
    if (result == null) return;
    setState(() {
      _savedRecords = [result, ..._savedRecords];
    });
    await _persistRecords();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ الحساب على جهازك.')),
    );
  }

  Future<void> _deleteRecord(String id) async {
    setState(() {
      _savedRecords.removeWhere((item) => item.id == id);
    });
    await _persistRecords();
  }

  void _clearForm() {
    _titleController.clear();
    _unitBuyController.clear();
    _countController.clear();
    _feedCareController.clear();
    _extraCostController.clear();
    _unitSellController.clear();
    _cycleDaysController.clear();
    setState(() {
      _currentResult = null;
      _errorMessage = null;
    });
  }

  String _formatNumber(double value, {int decimals = 2}) {
    if (value.isInfinite || value.isNaN) return 'غير محدد';
    return value.toStringAsFixed(decimals);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('حاسبة جدوى واستثمار الثروة الحيوانية'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'مسح الحقول',
            onPressed: _clearForm,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTypeSelector(colorScheme),
              const SizedBox(height: 16),
              _buildInputForm(colorScheme),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: colorScheme.onErrorContainer),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'احسب الجدوى وفترة الاسترداد',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              if (_currentResult != null) ...[
                const SizedBox(height: 20),
                _buildResultCard(_currentResult!, colorScheme),
              ],
              const SizedBox(height: 24),
              _buildSavedSection(colorScheme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSelector(ColorScheme colorScheme) {
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'اختر نوع المشروع',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SegmentedButton<ProjectType>(
              segments: ProjectType.values
                  .map(
                    (type) => ButtonSegment<ProjectType>(
                      value: type,
                      label: Text(type.labelAr),
                      icon: Icon(type.icon),
                    ),
                  )
                  .toList(),
              selected: {_selectedType},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  setState(() {
                    _selectedType = selection.first;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputForm(ColorScheme colorScheme) {
    final unitText = _selectedType.unitLabelAr;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'إدخال البيانات المالية والدورة',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'اسم الدراسة (اختياري)',
                  hintText: 'مثال: دورة تسمين شتوية',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _countController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'العدد ($unitText)',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          _parsePositiveInt(v ?? '') == null ? 'أدخل عددًا صحيحًا' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _cycleDaysController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'مدة الدورة (بالأيام)',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          _parsePositiveInt(v ?? '') == null ? 'أدخل أيام الدورة' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _unitBuyController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'سعر شراء ($unitText)',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => _parsePositiveDouble(v ?? '', allowZero: true) == null
                          ? 'قيمة غير صالحة'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _feedCareController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'علف ورعاية لكل $unitText',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => _parsePositiveDouble(v ?? '', allowZero: true) == null
                          ? 'قيمة غير صالحة'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _extraCostController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'مصاريف إضافية ثابتة',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => _parsePositiveDouble(v ?? '', allowZero: true) == null
                          ? 'قيمة غير صالحة'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _unitSellController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'سعر بيع ($unitText)',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => _parsePositiveDouble(v ?? '', allowZero: true) == null
                          ? 'قيمة غير صالحة'
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(CalculationRecord r, ColorScheme colorScheme) {
    final isProfitable = r.netProfit >= 0;
    final totalCapital = (r.unitBuyPrice * r.count) + (r.feedCareCostPerUnit * r.count) + r.extraCosts;
    final totalRevenue = r.unitSellPrice * r.count;

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withOpacity(0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    r.title,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _saveCurrentResult,
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('حفظ'),
                ),
              ],
            ),
            const Divider(height: 20),
            _metricRow('إجمالي رأس المال والتكاليف', _formatNumber(totalCapital)),
            _metricRow('إجمالي الإيرادات المتوقعة', _formatNumber(totalRevenue)),
            _metricRow(
              isProfitable ? 'صافي الربح' : 'صافي الخسارة',
              _formatNumber(r.netProfit),
              highlightColor: isProfitable ? Colors.green.shade800 : colorScheme.error,
            ),
            _metricRow('نسبة العائد على الاستثمار (ROI)', '${_formatNumber(r.roiPercent)}%'),
            _metricRow(
              'نقطة التعادل (${r.projectType.unitLabelAr})',
              r.breakEvenUnits.isInfinite
                  ? 'غير محققة بسعر البيع الحالي'
                  : '${_formatNumber(r.breakEvenUnits, decimals: 1)} وحدة',
            ),
            _metricRow(
              'مدة استرداد رأس المال (بالأشهر)',
              r.paybackMonths.isInfinite
                  ? 'لا يسترد (ربح سالب أو صفر)'
                  : '${_formatNumber(r.paybackMonths, decimals: 1)} شهر',
            ),
            _metricRow(
              'مدة استرداد رأس المال (بالسنوات)',
              r.paybackYears.isInfinite
                  ? 'لا يسترد (ربح سالب أو صفر)'
                  : '${_formatNumber(r.paybackYears, decimals: 2)} سنة',
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricRow(String label, String value, {Color? highlightColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: highlightColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedSection(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'الحسابات المحفوظة والمقارنة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_savedRecords.length} سجل',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_isLoadingHistory)
          const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
        else if (_savedRecords.isEmpty)
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'لا توجد حسابات محفوظة بعد. احسب أي مشروع واضغط "حفظ" لمقارنته لاحقًا.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ..._savedRecords.map(
            (item) => Card(
              elevation: 0,
              color: colorScheme.surfaceContainerLow,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(child: Icon(item.projectType.icon)),
                title: Text(
                  item.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${item.projectType.labelAr} • صافي: ${_formatNumber(item.netProfit)} • استرداد: ${item.paybackMonths.isInfinite ? 'غير متاح' : '${_formatNumber(item.paybackMonths, decimals: 1)} شهر (${_formatNumber(item.paybackYears, decimals: 2)} سنة)'} • ${item.createdAt}',
                ),
                trailing: IconButton(
                  tooltip: 'حذف',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteRecord(item.id),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
