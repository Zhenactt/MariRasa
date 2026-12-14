import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/customer/order_processing_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/widgets/marirasa_bag_icon.dart';
import 'package:ui_marirasa/screens/customer/customer_main_screen.dart';

class OrderProcessingScreen extends StatefulWidget {
  const OrderProcessingScreen({super.key});

  @override
  State<OrderProcessingScreen> createState() => _OrderProcessingScreenState();
}

class _OrderProcessingScreenState extends State<OrderProcessingScreen>
    with SingleTickerProviderStateMixin
    implements OrderProcessingView {
  bool _isSuccess = false;
  late AnimationController _animController;
  late Animation<double> _pulseAnimation;
  late final OrderProcessingPresenter _presenter;

  @override
  void initState() {
    super.initState();
    _presenter = OrderProcessingPresenter()..attachView(this);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _presenter.startProcessingSimulation();
  }

  @override
  void dispose() {
    _presenter.cancel();
    _presenter.detachView();
    _animController.dispose();
    super.dispose();
  }

  @override
  void onOrderSuccess() {
    if (mounted) {
      setState(() {
        _isSuccess = true;
      });
      _animController.stop();
      _animController.value = 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SizedBox.expand(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Main content centered both horizontally and vertically
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Animated icon / checkmark
                      AnimatedBuilder(
                        animation: _animController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _isSuccess ? 1.0 : _pulseAnimation.value,
                            child: _buildIconCircle(),
                          );
                        },
                      ),
                      const SizedBox(height: 32),
                      // Title
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        child: Text(
                          _isSuccess ? 'Pesanan Sukses' : 'Pesanan sedang di proses :D',
                          key: ValueKey(_isSuccess ? 'title_success' : 'title_loading'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Subtitle
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        child: Text(
                          _isSuccess
                              ? 'Tunggu sebentar yaa,\nMakananmu sedang di antar\ndalam 15 menit!'
                              : 'Tunggu sebentar, pesanan anda\nsedang di proses!',
                          key: ValueKey(
                              _isSuccess ? 'sub_success' : 'sub_loading'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textGrey,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Button pinned to the bottom on success without shifting the center content
              Positioned(
                left: 32,
                right: 32,
                bottom: 24,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.4),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOut,
                        )),
                        child: child,
                      ),
                    );
                  },
                  child: _isSuccess
                      ? ElevatedButton(
                          key: const ValueKey('button_visible'),
                          onPressed: () {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const CustomerMainScreen(initialIndex: 1),
                              ),
                              (route) => false,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size(double.infinity, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                            elevation: 2,
                          ),
                          child: const Text(
                            'Lihat Pesanan Saya',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('button_hidden')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconCircle() {
    return SizedBox(
      width: 130,
      height: 130,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Soft pink background circle
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
            ),
            // Main circle with icon
            Container(
              width: 95,
              height: 95,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  switchInCurve: Curves.easeOut,
                  transitionBuilder: (child, animation) {
                    return ScaleTransition(scale: animation, child: child);
                  },
                  child: _isSuccess
                      ? const Icon(
                          Icons.check,
                          key: ValueKey('check'),
                          color: Colors.white,
                          size: 48,
                        )
                      : const MariRasaBagIcon(
                          key: ValueKey('bag'),
                          size: 36,
                          backgroundColor: Colors.transparent,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
