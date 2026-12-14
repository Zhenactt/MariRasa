import 'package:flutter/material.dart';
import 'package:ui_marirasa/screens/auth/login_screen.dart';
import 'package:ui_marirasa/presenters/auth/welcome_presenter.dart';
import 'package:ui_marirasa/widgets/wave_header.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> implements WelcomeView {
  late final WelcomePresenter _presenter;

  @override
  void initState() {
    super.initState();
    _presenter = WelcomePresenter()..attachView(this);
  }

  @override
  void dispose() {
    _presenter.detachView();
    super.dispose();
  }

  @override
  void openCustomerLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double headerHeight = (constraints.maxHeight * 0.58).clamp(
              280.0,
              520.0,
            );

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Topographic wave header with white wave curve
                      TopographicWaveHeader(
                        height: headerHeight,
                        imagePath: 'assets/images/welcome_wave.png',
                      ),
                      // Bottom content area
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 14),
                              const Text(
                                'Selamat Datang👋',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF262626),
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Selamat datang di aplikasi pemesanan\nMariRasa',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF9E9E9E),
                                  height: 1.4,
                                ),
                              ),
                              const Spacer(),
                              // "Berikutnya" button row
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 24,
                                  top: 12,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Berikutnya',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF9E9E9E),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: _presenter.continueToLogin,
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFE94B64),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.arrow_forward,
                                          color: Colors.white,
                                          size: 22,
                                        ),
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
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
