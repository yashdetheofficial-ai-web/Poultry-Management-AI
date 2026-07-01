import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:animate_do/animate_do.dart';
import 'package:poultry_ai/l10n/app_localizations.dart';
import '../../../core/constants/colors.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _floatController;
  late Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: -8.0, end: 8.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenHeight = size.height;
    final isShortScreen = screenHeight < 650;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Subtle particle background dots
          _buildParticleBackground(size),

          Column(
            children: [
              // ─── TOP: SKIP BUTTON ───────────────────────────────
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: FadeIn(
                      child: TextButton(
                        onPressed: () => context.go('/language'),
                        child: Text(
                          AppLocalizations.of(context)!.skip,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ─── HERO CARD WITH CHICKEN IMAGE ────────────────────
              Expanded(
                flex: isShortScreen ? 5 : 6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FadeInDown(
                    duration: const Duration(milliseconds: 900),
                    child: _buildHeroCard(size),
                  ),
                ),
              ),

              SizedBox(height: isShortScreen ? 12 : 24),

              // ─── BOTTOM TEXT + CONTROLS ──────────────────────────
              Expanded(
                flex: isShortScreen ? 5 : 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Heading
                      FadeInUp(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 200),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: AppLocalizations.of(context)!.onboardingTitle1,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: isShortScreen ? 20 : 24,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                              ),
                              TextSpan(
                                text: AppLocalizations.of(context)!.onboardingTitle2,
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: isShortScreen ? 20 : 24,
                                  fontWeight: FontWeight.bold,
                                  height: 1.4,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0x8000FF88),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: isShortScreen ? 8 : 14),

                      // Description
                      FadeInUp(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 400),
                        child: Text(
                          AppLocalizations.of(context)!.onboardingDesc,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: isShortScreen ? 12 : 14,
                            height: 1.6,
                          ),
                        ),
                      ),

                      const Spacer(),

                      // Page Indicator + NEXT Button row
                      FadeInUp(
                        duration: const Duration(milliseconds: 800),
                        delay: const Duration(milliseconds: 600),
                        child: Padding(
                          padding: EdgeInsets.only(bottom: isShortScreen ? 16 : 36),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Page indicators
                              Row(
                                children: [
                                  _buildDot(true),
                                  const SizedBox(width: 6),
                                  _buildDot(false),
                                  const SizedBox(width: 6),
                                  _buildDot(false),
                                ],
                              ),
                              // NEXT button
                              _buildNextButton(context),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(Size size) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D1F1A), Color(0xFF0A1512)],
        ),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Circuit pattern overlay
          Positioned.fill(child: _buildCircuitPattern()),

          // Floating chicken image with animation
          AnimatedBuilder(
            animation: _floatAnimation,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, _floatAnimation.value),
              child: child,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Image.asset(
                'assets/images/onboarding_hero.png',
                fit: BoxFit.contain,
              ),
            ),
          ),

          // Floating AI Icon: Top-left — heartbeat
          Positioned(
            top: 20,
            left: 20,
            child: _buildFloatingIcon(Icons.monitor_heart_outlined, delay: 0),
          ),
          // Floating AI Icon: Top-right — analytics
          Positioned(
            top: 60,
            right: 20,
            child: _buildFloatingIcon(Icons.bar_chart_rounded, delay: 300),
          ),
          // Floating AI Icon: Mid-left — currency
          Positioned(
            top: 140,
            left: 20,
            child: _buildFloatingIcon(Icons.currency_exchange, delay: 600),
          ),
          // Floating AI Icon: Mid-right — analytics chart
          Positioned(
            bottom: 100,
            right: 20,
            child: _buildFloatingIcon(Icons.insert_chart_outlined_rounded, delay: 900),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingIcon(IconData icon, {required int delay}) {
    return FadeInDown(
      delay: Duration(milliseconds: delay),
      child: AnimatedBuilder(
        animation: _floatController,
        builder: (_, child) {
          final offset = math.sin(
                  (_floatController.value * 2 * math.pi) + (delay * 0.001)) *
              5;
          return Transform.translate(
            offset: Offset(0, offset),
            child: child,
          );
        },
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFF0D1F1A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.15),
                blurRadius: 10,
              ),
            ],
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
      ),
    );
  }

  Widget _buildCircuitPattern() {
    return CustomPaint(painter: _CircuitPainter());
  }

  Widget _buildDot(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: isActive ? 28 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary : AppColors.border,
        borderRadius: BorderRadius.circular(4),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.5),
                  blurRadius: 8,
                  spreadRadius: 1,
                )
              ]
            : [],
      ),
    );
  }

  Widget _buildNextButton(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/language'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.45),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.of(context)!.next,
              style: const TextStyle(
                color: AppColors.background,
                fontSize: 15,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded, color: AppColors.background, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildParticleBackground(Size size) {
    return CustomPaint(
      size: size,
      painter: _ParticlePainter(),
    );
  }
}

// ─── Custom painters ──────────────────────────────────────────────────────────

class _CircuitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00FF88).withValues(alpha: 0.06)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Horizontal lines
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    // Vertical lines
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Glow circle at bottom center (holographic platform)
    final glowPaint = Paint()
      ..color = const Color(0xFF00FF88).withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.82),
        width: size.width * 0.55,
        height: 24,
      ),
      glowPaint,
    );

    final ringPaint = Paint()
      ..color = const Color(0xFF00FF88).withValues(alpha: 0.25)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.82),
        width: size.width * 0.55,
        height: 22,
      ),
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(_CircuitPainter oldDelegate) => false;
}

class _ParticlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF00FF88).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final positions = [
      Offset(size.width * 0.1, size.height * 0.1),
      Offset(size.width * 0.9, size.height * 0.15),
      Offset(size.width * 0.05, size.height * 0.5),
      Offset(size.width * 0.95, size.height * 0.45),
      Offset(size.width * 0.2, size.height * 0.85),
      Offset(size.width * 0.8, size.height * 0.9),
    ];

    for (final pos in positions) {
      canvas.drawCircle(pos, 2, paint);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => false;
}
