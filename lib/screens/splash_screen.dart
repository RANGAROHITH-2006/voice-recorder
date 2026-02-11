import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' as math;
import '../bloc/auth/auth_bloc.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late AnimationController _fadeController;
  bool _hasNavigated = false;
  bool _sessionRequestSent = false;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    _waveController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeController.forward();
    _checkSession();
  }

  Future<void> _checkSession() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted || _hasNavigated) return;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('auth_token');

    print(
      'Checking session - Token exists: ${token != null && token.isNotEmpty}',
    );

    if (token != null && token.isNotEmpty) {
      // User has a token, try to validate session through BLoC
      _sessionRequestSent = true;
      context.read<AuthBloc>().add(
        SessionRequest(
          onSuccess: (user) {
            print('Session validated successfully - navigating to home');
            if (mounted && !_hasNavigated) {
              _hasNavigated = true;
              context.go('/home');
            }
          },
        ),
      );
    } else {
      // No token, go to login
      print('No token found - navigating to login');
      if (!_hasNavigated) {
        _hasNavigated = true;
        context.go('/login');
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // Only respond to failure if we actually sent a session request
        if (_sessionRequestSent &&
            state.status == AuthStatus.failure &&
            !_hasNavigated) {
          print('Session validation failed - navigating to login');
          _hasNavigated = true;
          if (mounted) {
            context.go('/login');
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeController,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animated Microphone with Pulse Rings
                  _buildAnimatedMicrophone(),
                  const SizedBox(height: 40),
                  // Sound wave visualization
                  _buildSoundWave(),
                  const SizedBox(height: 20),
                  // App Title
                  _buildAppTitle(),
                  const SizedBox(height: 12),
                  // Tagline
                  _buildTagline(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedMicrophone() {
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer pulse rings
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return CustomPaint(
                size: const Size(220, 220),
                painter: _PulseRingPainter(
                  progress: _pulseController.value,
                  color: const Color(0xFFE53935),
                ),
              );
            },
          ),
          // Microphone icon container with gradient
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFE53935).withOpacity(0.2),
                  Colors.black,
                ],
                stops: const [0.0, 0.7],
              ),
              border: Border.all(color: const Color(0xFFE53935), width: 3),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFFFFF).withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(Icons.mic, color: Color(0xFFFFFFFF), size: 42),
          ),
        ],
      ),
    );
  }

  Widget _buildSoundWave() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return CustomPaint(
          size: const Size(300, 50),
          painter: _SoundWavePainter(
            progress: _waveController.value,
            color: const Color(0xFFFFFFFF),
          ),
        );
      },
    );
  }

  Widget _buildAppTitle() {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFFE53935), Color(0xFFFF6B6B)],
      ).createShader(bounds),
      child: const Text(
        'Voice Recorder',
        style: TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildTagline() {
    return Text(
      'Capture your thoughts, anytime',
      style: TextStyle(
        color: Colors.grey[500],
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ============================================================================
// IMPROVED PULSE RING PAINTER
// ============================================================================

class _PulseRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _PulseRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 5;

    // Draw 3 animated rings with improved easing
    for (int i = 0; i < 3; i++) {
      final delay = i * 0.3;
      final ringProgress = ((progress + delay) % 1.0);

      // Easing function for smoother animation
      final easedProgress = _easeOutCubic(ringProgress);

      final radius = baseRadius + (easedProgress * baseRadius * 2.2);
      final opacity = (1 - easedProgress) * 0.7;

      final paint = Paint()
        ..color = color.withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5 - (easedProgress * 2); // Thinner as it expands

      canvas.drawCircle(center, radius, paint);
    }
  }

  num _easeOutCubic(double t) {
    return 1 - math.pow(1 - t, 3);
  }

  @override
  bool shouldRepaint(covariant _PulseRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// ============================================================================
// IMPROVED SOUND WAVE PAINTER - Equalizer Style
// ============================================================================

class _SoundWavePainter extends CustomPainter {
  final double progress;
  final Color color;

  _SoundWavePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;
    final barWidth = 4.0;
    final barSpacing = 7.0;
    final totalBars = (size.width / (barWidth + barSpacing)).floor();

    for (int i = 0; i < totalBars; i++) {
      final x = (i * (barWidth + barSpacing)) + (barSpacing / 2);

      // Multiple wave layers for richer effect
      final phase1 = (i / totalBars) * 2 * math.pi + (progress * 2 * math.pi);
      final phase2 = (i / totalBars) * 3 * math.pi - (progress * 3 * math.pi);
      final phase3 = (i / totalBars) * 4 * math.pi + (progress * 1.5 * math.pi);

      final amplitude1 = math.sin(phase1) * 0.5 + 0.5;
      final amplitude2 = math.sin(phase2) * 0.3 + 0.3;
      final amplitude3 = math.sin(phase3) * 0.2 + 0.2;
      final combinedAmplitude = (amplitude1 + amplitude2 + amplitude3) / 3;

      // Vary bar heights more dynamically
      final baseHeight = 6.0;
      final maxHeight = 80.0;
      final barHeight = baseHeight + (combinedAmplitude * maxHeight);

      // Add opacity gradient based on position for depth effect
      final positionFactor = (i / totalBars);
      final opacity = 0.5 + (math.sin(positionFactor * math.pi) * 0.5);

      // Color variation - slightly lighter at edges
      final colorVariation = Color.lerp(
        color,
        color.withOpacity(0.8),
        (1 - opacity) * 0.3,
      )!;

      final barPaint = paint..color = colorVariation.withOpacity(opacity);

      canvas.drawLine(
        Offset(x, centerY - barHeight / 2),
        Offset(x, centerY + barHeight / 2),
        barPaint,
      );
    }

    // Add subtle glow effect at center
    _drawCenterGlow(canvas, size, centerY);
  }

  void _drawCenterGlow(Canvas canvas, Size size, double centerY) {
    final glowPaint = Paint()
      ..color = color.withOpacity(0.1)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

    canvas.drawLine(Offset(0, centerY), Offset(size.width, centerY), glowPaint);
  }

  @override
  bool shouldRepaint(covariant _SoundWavePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
