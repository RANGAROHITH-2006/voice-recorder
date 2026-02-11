import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../bloc/auth/auth_bloc.dart';
import '../services/user_preferences_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _waveController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Create Google Sign In instance
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
        // Recommended: add your web client ID
        // serverClientId: 'YOUR_WEB_CLIENT_ID',
      );

      // Force account picker every time
      await googleSignIn.disconnect().catchError((_) {});
      await googleSignIn.signOut();

      // Sign in
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Get authentication tokens
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Debug prints
      print("========== GOOGLE DEBUG ==========");
      print("Email: ${googleUser.email}");
      print("Display Name: ${googleUser.displayName}");
      print("ID TOKEN: ${googleAuth.idToken}");
      print("ACCESS TOKEN: ${googleAuth.accessToken}");
      print("==================================");

      // Create Firebase credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);

      final User? firebaseUser = userCredential.user;
      final firebaseIdToken = await firebaseUser!.getIdToken();

      print("FIREBASE ID TOKEN: $firebaseIdToken");

      if (firebaseUser != null && mounted) {
        // Debug prints
        print("========== FIREBASE DEBUG ==========");
        print("Firebase UID: ${firebaseUser.uid}");
        print("Firebase Email: ${firebaseUser.email}");
        print("====================================");

        final String deviceId = firebaseUser.uid;

        // Split display name
        final nameParts = (googleUser.displayName ?? '').split(' ');
        final firstName = nameParts.isNotEmpty ? nameParts.first : '';
        final lastName = nameParts.length > 1
            ? nameParts.sublist(1).join(' ')
            : '';

        // Save user data locally
        await UserPreferencesService.saveUserData(
          email: googleUser.email,
          firstName: firstName,
          lastName: lastName,
          profileImageUrl: googleUser.photoUrl,
        );

        context.read<AuthBloc>().add(
          LoginWithGoogle(
            firstName: firstName,
            lastName: lastName,
            email: googleUser.email,
            deviceId: deviceId,
            firebaseUserId: firebaseUser.uid, // Send Firebase UID, not token
            googleIdToken: firebaseIdToken ?? '', // Send Firebase ID token
            pushToken: '',
            oldUserId: '',
            onSuccess: (user) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
                context.go('/home');
              }
            },
            onError: (message) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(message)));
              }
            },
          ),
        );
      }
    } catch (e) {
      print('Google Sign-In Error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign in failed: ${e.toString()}')),
        );
      }
    }
  }

  // Future<void> _handleAppleSignIn() async {
  //   if (_isLoading) return;

  //   // Apple Sign In is only available on iOS and macOS
  //   if (!Platform.isIOS && !Platform.isMacOS) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Apple Sign In is only available on iOS')),
  //     );
  //     return;
  //   }

  //   setState(() {
  //     _isLoading = true;
  //   });

  //   try {
  //     final appleProvider = AppleAuthProvider();
  //     appleProvider.addScope('email');
  //     appleProvider.addScope('name');

  //     final UserCredential userCredential = await FirebaseAuth.instance
  //         .signInWithProvider(appleProvider);

  //     final User? firebaseUser = userCredential.user;

  //     if (firebaseUser != null && mounted) {
  //       final String deviceId = firebaseUser.uid;

  //       // Get name parts
  //       final nameParts = (firebaseUser.displayName ?? '').split(' ');
  //       final firstName = nameParts.isNotEmpty ? nameParts.first : '';
  //       final lastName = nameParts.length > 1
  //           ? nameParts.sublist(1).join(' ')
  //           : '';

  //       // Get ID token
  //       final idToken = await firebaseUser.getIdToken();

  //       context.read<AuthBloc>().add(
  //         LoginWithApple(
  //           firstName: firstName,
  //           lastName: lastName,
  //           email: firebaseUser.email ?? '',
  //           deviceId: deviceId,
  //           firebaseUserId: firebaseUser.uid,
  //           appleIdToken: idToken ?? '',
  //           pushToken: '',
  //           oldUserId: '',
  //           onSuccess: (user) {
  //             if (mounted) {
  //               setState(() {
  //                 _isLoading = false;
  //               });
  //               context.go('/home');
  //             }
  //           },
  //           onError: (message) {
  //             if (mounted) {
  //               setState(() {
  //                 _isLoading = false;
  //               });
  //               ScaffoldMessenger.of(
  //                 context,
  //               ).showSnackBar(SnackBar(content: Text(message)));
  //             }
  //           },
  //         ),
  //       );
  //     }
  //   } catch (e) {
  //     print('Apple Sign-In Error: $e');
  //     if (mounted) {
  //       setState(() {
  //         _isLoading = false;
  //       });
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('Sign in failed: ${e.toString()}')),
  //       );
  //     }
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const Spacer(flex: 1),
              // Animated Microphone with pulse rings
              _buildAnimatedMicrophone(),
              const SizedBox(height: 40),
              // Sound wave visualization
              _buildSoundWave(),
              const SizedBox(height: 60),
              // Welcome text
              const Text(
                'Welcome Back to',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Text(
                'Voice Recorder',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Record. Save. Relive your voice.',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const Spacer(flex: 1),
              // Continue with Google button
              _buildSocialButton(
                text: 'Continue with Google',
                icon: 'assets/svgs/google.svg',
                backgroundColor: Colors.white,
                textColor: Colors.black,
                onTap: _handleGoogleSignIn,
              ),
              const SizedBox(height: 12),
              // Continue with Apple button
              _buildSocialButton(
                text: 'Continue with Apple',
                icon: '',
                backgroundColor: Colors.transparent,
                textColor: Colors.white,
                borderColor: Colors.grey[800],
                onTap: () => context.go('/home'),
              ),
              const SizedBox(height: 16),
              // Loading indicator
              if (_isLoading)
                const CircularProgressIndicator(color: Color(0xFFE53935)),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedMicrophone() {
    return SizedBox(
      width: 200,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer pulse rings
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return CustomPaint(
                size: const Size(200, 200),
                painter: PulseRingPainter(
                  progress: _pulseController.value,
                  color: const Color(0xFFE53935),
                ),
              );
            },
          ),
          // Microphone icon container
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black,
              border: Border.all(color: const Color(0xFFE53935), width: 2),
            ),
            child: const Icon(Icons.mic, color: Color(0xFFE53935), size: 36),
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
          size: const Size(280, 60),
          painter: SoundWavePainter(
            progress: _waveController.value,
            color: const Color(0xFFE53935),
          ),
        );
      },
    );
  }

  Widget _buildSocialButton({
    required String text,
    required String icon,
    required Color backgroundColor,
    required Color textColor,
    Color? borderColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(28),
          border: borderColor != null
              ? Border.all(color: borderColor, width: 1)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (text == 'Continue with Google')
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(color: Colors.white),
                child: Center(
                  child: SvgPicture.asset(icon, width: 20, height: 20),
                ),
              )
            else if (icon == '')
              Icon(Icons.apple, color: textColor, size: 24),
            const SizedBox(width: 12),
            Text(
              text,
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PulseRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  PulseRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    for (int i = 0; i < 3; i++) {
      final ringProgress = (progress + (i * 0.33)) % 1.0;
      final radius = 40 + (ringProgress * 60);
      final opacity = (1 - ringProgress) * 0.5;

      final paint = Paint()
        ..color = color.withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant PulseRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class SoundWavePainter extends CustomPainter {
  final double progress;
  final Color color;

  SoundWavePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;
    final barWidth = 3.0;
    final barSpacing = 5.0;
    final totalBars = (size.width / (barWidth + barSpacing)).floor();

    for (int i = 0; i < totalBars; i++) {
      final x = i * (barWidth + barSpacing);
      final phase = (i / totalBars) * 2 * math.pi + (progress * 2 * math.pi);
      final amplitude = math.sin(phase) * 0.5 + 0.5;
      final barHeight = 8 + (amplitude * 40);

      canvas.drawLine(
        Offset(x, centerY - barHeight / 2),
        Offset(x, centerY + barHeight / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SoundWavePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
