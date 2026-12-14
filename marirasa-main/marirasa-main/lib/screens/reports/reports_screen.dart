import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/seller/reports_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';

class ReportsScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const ReportsScreen({super.key, this.activeTabNotifier});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> implements ReportsView {
  late final ReportsPresenter _presenter;
  bool _isLoading = false;
  List<String> _periods = [
    'Hari Ini',
    'Minggu Ini',
    'Bulan Ini',
    'Pilih Tanggal',
  ];
  String _selectedPeriod = 'Hari Ini';
  SellerSalesReport? _report;
  double _withdrawableBalance = 0;
  List<Map<String, dynamic>> _payouts = [];

  @override
  void initState() {
    super.initState();
    _presenter = ReportsPresenter()..attachView(this);
    _presenter.loadReport();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 3) {
      _presenter.loadReport(showLoading: false);
    }
  }

  @override
  void dispose() {
    widget.activeTabNotifier?.removeListener(_onTabChanged);
    _presenter.detachView();
    super.dispose();
  }

  @override
  void showLoading() {
    if (mounted) setState(() => _isLoading = true);
  }

  @override
  void hideLoading() {
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void showPeriods(List<String> periods, String selectedPeriod) {
    if (mounted) {
      setState(() {
        _periods = periods;
        _selectedPeriod = selectedPeriod;
      });
    }
  }

  @override
  void showReportData(SellerSalesReport report) {
    if (mounted) {
      setState(() {
        _report = report;
      });
    }
  }

  @override
  void showPayoutInfo({
    required double balance,
    required List<Map<String, dynamic>> payouts,
  }) {
    if (mounted) {
      setState(() {
        _withdrawableBalance = balance;
        _payouts = payouts;
      });
    }
  }

  @override
  void showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.primary),
      );
    }
  }

  @override
  void showPayoutSuccess(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.green),
      );
    }
  }

  void _openPayoutSheet() {
    final destinations = const ['BCA', 'BRI', 'Mandiri', 'DANA'];
    var selectedBank = destinations.first;
    final accountCtrl = TextEditingController();
    final amountCtrl = TextEditingController(
      text: _withdrawableBalance >= 20000
          ? '20000'
          : _withdrawableBalance.toInt().toString(),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ajukan Pencairan Dana Toko',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Saldo dapat dicairkan: Rp ${formatPrice(_withdrawableBalance)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGrey,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: destinations.map((bank) {
                    return ChoiceChip(
                      label: Text(bank),
                      selected: selectedBank == bank,
                      selectedColor: AppColors.primaryLight.withValues(
                        alpha: 0.45,
                      ),
                      onSelected: (_) =>
                          setSheetState(() => selectedBank = bank),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: accountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Rekening / E-Wallet',
                    hintText: 'Contoh: 1234567890',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Pencairan (Rp)',
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountCtrl.text.trim()) ?? 0;
                    final acct = accountCtrl.text.trim();
                    final navigator = Navigator.of(ctx);
                    final ok = await _presenter.requestPayout(
                      amount: amount,
                      destination: acct.isEmpty ? '' : '$selectedBank ($acct)',
                    );
                    if (ok && ctx.mounted) navigator.pop();
                  },
                  child: const Text('Ajukan Pencairan'),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      accountCtrl.dispose();
      amountCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Laporan Penjualan',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(
              Icons.notifications_outlined,
              color: AppColors.textDark,
              size: 26,
            ),
          ),
        ],
      ),
      body: _isLoading && _report == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => _presenter.loadReport(showLoading: false),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Period filter chips
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _periods.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final period = _periods[index];
                        final isSelected = _selectedPeriod == period;
                        return GestureDetector(
                          onTap: () => _presenter.onPeriodSelected(period),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.divider,
                              ),
                            ),
                            child: Text(
                              period,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.white
                                    : AppColors.textGrey,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Revenue card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Pendapatan',
                          style: TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              'Rp ${formatPrice(_report?.totalRevenue ?? 4500000)}',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.green.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.trending_up,
                                    color: AppColors.green,
                                    size: 14,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    '+12.5%',
                                    style: TextStyle(
                                      color: AppColors.green,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Stats row
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatBox(
                          'Pesanan Selesai',
                          '${_report?.totalOrders ?? 142}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatBox(
                          'Rata-rata Pesanan',
                          'Rp ${formatPrice(_report?.avgOrderValue ?? 31690)}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Bar chart
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Grafik Penjualan',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 160,
                          child: CustomPaint(
                            painter: _BarChartPainter(
                              data:
                                  _report?.chartData ??
                                  [0.4, 0.55, 0.45, 0.65, 0.5, 0.75, 0.85],
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children:
                              (_report?.chartLabels ??
                                      [
                                        '08:00',
                                        '10:00',
                                        '12:00',
                                        '14:00',
                                        '16:00',
                                        '18:00',
                                        '20:00',
                                      ])
                                  .map(
                                    (l) => Text(
                                      l,
                                      style: const TextStyle(
                                        color: AppColors.textGrey,
                                        fontSize: 10,
                                      ),
                                    ),
                                  )
                                  .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Top menus
                  const Text(
                    'Menu Terlaris',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...(_report?.topSellingItems ?? mockTopMenus)
                      .asMap()
                      .entries
                      .map((entry) {
                        final index = entry.key + 1;
                        final item = entry.value;
                        return _buildTopMenuItem(index, item);
                      }),
                  const SizedBox(height: 16),

                  // Saldo Toko & Pencairan Dana
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Saldo Toko Tersedia',
                                    style: TextStyle(
                                      color: AppColors.textGrey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Rp ${formatPrice(_withdrawableBalance)}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _openPayoutSheet,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                              ),
                              child: const Text(
                                'Tarik Dana',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        if (_payouts.isNotEmpty) ...[
                          const Divider(height: 20, color: AppColors.divider),
                          const Text(
                            'Riwayat Pencairan Terakhir',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ..._payouts.take(3).map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    p['destination']?.toString() ?? '-',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textGrey,
                                    ),
                                  ),
                                  Text(
                                    '-Rp ${formatPrice((p['amount'] as num?)?.toDouble() ?? 0)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMenuItem(int rank, DailySalesItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  'Rp ${formatPrice(item.price)}',
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.portions}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.textDark,
                ),
              ),
              const Text(
                'Porsi',
                style: TextStyle(color: AppColors.textGrey, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<double> data;
  _BarChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final barWidth = size.width / (data.length * 2 - 1);
    final paintBar = Paint()..color = AppColors.primary;
    final paintBg = Paint()..color = AppColors.background;

    // Background bars
    for (int i = 0; i < data.length; i++) {
      final left = i * barWidth * 2;
      final rect = Rect.fromLTWH(left, 0, barWidth, size.height);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rrect, paintBg);
    }

    // Filled bars
    for (int i = 0; i < data.length; i++) {
      final left = i * barWidth * 2;
      final barH = data[i] * size.height;
      final rect = Rect.fromLTWH(left, size.height - barH, barWidth, barH);
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rrect, paintBar);
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.data != data;
}
