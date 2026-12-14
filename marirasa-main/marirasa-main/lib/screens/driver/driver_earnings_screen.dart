import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/driver/driver_earnings_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/utils/formatters.dart';

class DriverEarningsScreen extends StatefulWidget {
  final ValueListenable<int>? activeTabNotifier;

  const DriverEarningsScreen({super.key, this.activeTabNotifier});

  @override
  State<DriverEarningsScreen> createState() => _DriverEarningsScreenState();
}

class _DriverEarningsScreenState extends State<DriverEarningsScreen>
    implements DriverEarningsView {
  late final DriverEarningsPresenter _presenter;
  bool _isLoading = true;
  List<String> _periods = const ['Hari Ini', 'Minggu Ini', 'Bulan Ini'];
  String _selectedPeriod = 'Hari Ini';
  DriverEarningsReport? _report;

  @override
  void initState() {
    super.initState();
    _presenter = DriverEarningsPresenter()..attachView(this);
    _presenter.loadReport();
    widget.activeTabNotifier?.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (widget.activeTabNotifier?.value == 3) {
      _presenter.loadReport(showLoading: false, syncRemote: true);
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
  void showReport(DriverEarningsReport report) {
    if (mounted) setState(() => _report = report);
  }

  @override
  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.primaryDark : AppColors.green,
      ),
    );
  }

  void _openWithdrawSheet(double balance) {
    final destinations = const ['BCA', 'BRI', 'DANA', 'GoPay'];
    String selectedDest = destinations.first;
    final accountCtrl = TextEditingController();
    final amountCtrl = TextEditingController(
      text: balance >= 20000 ? '20000' : balance.toInt().toString(),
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
                  'Tarik Saldo Kurir',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Saldo tersedia: Rp ${formatPrice(balance)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGrey,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pilih Bank / E-Wallet',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: destinations.map((dest) {
                    final selected = selectedDest == dest;
                    return ChoiceChip(
                      label: Text(dest),
                      selected: selected,
                      selectedColor: AppColors.primaryLight.withValues(
                        alpha: 0.45,
                      ),
                      onSelected: (_) =>
                          setSheetState(() => selectedDest = dest),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: accountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Rekening / No. HP E-Wallet',
                    hintText: 'Contoh: 081234567899',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Penarikan (Rp)',
                    hintText: 'Contoh: 20000',
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountCtrl.text.trim()) ?? 0;
                    final acct = accountCtrl.text.trim();
                    final destLabel = acct.isEmpty
                        ? ''
                        : '$selectedDest ($acct)';
                    final navigator = Navigator.of(ctx);
                    final ok = await _presenter.withdraw(
                      amount: amount,
                      destination: destLabel,
                    );
                    if (ok && ctx.mounted) {
                      navigator.pop();
                    }
                  },
                  child: const Text('Konfirmasi Tarik Saldo'),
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
    final report = _report;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.account_balance_wallet_outlined,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: const Text('Pendapatan Kurir'),
      ),
      body: _isLoading && report == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  _presenter.loadReport(showLoading: false, syncRemote: true),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Wallet card with withdraw button
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Saldo Dompet Kurir',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Rp ${formatPrice(report?.walletBalance ?? 0)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () =>
                              _openWithdrawSheet(report?.walletBalance ?? 0),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            'Tarik Saldo',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Period filter chips
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _periods.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final period = _periods[index];
                        final isSelected = _selectedPeriod == period;
                        return GestureDetector(
                          onTap: () => _presenter.onPeriodChanged(index),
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

                  // Summary stats row
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatBox(
                          'Pendapatan ($_selectedPeriod)',
                          'Rp ${formatPrice(report?.totalEarnings ?? 0)}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatBox(
                          'Total Trip / Rata-rata',
                          '${report?.totalTrips ?? 0}x • Rp ${formatPrice(report?.avgEarningsPerTrip ?? 0)}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Chart card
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
                          'Grafik Pendapatan Pengantaran',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 140,
                          child: CustomPaint(
                            painter: _DriverBarChartPainter(
                              data: report?.chartData ?? const [0],
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: (report?.chartLabels ?? const [])
                              .map(
                                (label) => Text(
                                  label,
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
                  const SizedBox(height: 20),

                  // Transaction history
                  const Text(
                    'Riwayat Transaksi',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if ((report?.transactions ?? []).isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text(
                          'Belum ada transaksi pendapatan',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                      ),
                    )
                  else
                    ...(report?.transactions ?? []).map(_buildTransactionTile),
                ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(DriverTransactionModel trx) {
    final isOut = trx.isWithdrawal;
    final amountAbs = trx.amount.abs();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: isOut
                ? AppColors.primaryLight.withValues(alpha: 0.3)
                : AppColors.green.withValues(alpha: 0.14),
            child: Icon(
              isOut ? Icons.arrow_upward : Icons.delivery_dining,
              color: isOut ? AppColors.primary : AppColors.green,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trx.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  trx.subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isOut ? '-' : '+'}Rp ${formatPrice(amountAbs)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: isOut ? AppColors.primary : AppColors.green,
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverBarChartPainter extends CustomPainter {
  final List<double> data;
  _DriverBarChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final barWidth = size.width / (data.length * 2 - 1);
    final paintBar = Paint()..color = AppColors.primary;
    final paintBg = Paint()..color = AppColors.background;

    for (int i = 0; i < data.length; i++) {
      final left = i * barWidth * 2;
      final rect = Rect.fromLTWH(left, 0, barWidth, size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        paintBg,
      );
    }

    for (int i = 0; i < data.length; i++) {
      final left = i * barWidth * 2;
      final barH = data[i] * size.height;
      if (barH <= 0) continue;
      final rect = Rect.fromLTWH(left, size.height - barH, barWidth, barH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        paintBar,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DriverBarChartPainter oldDelegate) =>
      oldDelegate.data != data;
}
