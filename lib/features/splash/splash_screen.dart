import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../services/auth_service.dart';


/// Splash screen with animated LIAR logo, neon glow, and nebula background.
class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _glowController;
  late AnimationController _scaleController;

  @override
  void initState() {
    super.initState();
    
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    // Sign in anonymously if not already signed in (guest mode)
    Future.delayed(const Duration(seconds: 3), () async {
      if (!mounted) return;
      try {
        await AuthService().signInAnonymously();
      } catch (_) {
        // Anonymous auth not enabled yet — continue as unauthenticated guest
      }
      if (mounted) context.go('/home');
    });

  }

  @override
  void dispose() {
    _glowController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          // Nebula background (animated gradient blobs)
          Positioned.fill(
            child: _buildNebulaBackground(),
          ),
          // Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo with glow
                ScaleTransition(
                  scale: Tween(begin: 0.95, end: 1.05)
                      .animate(_scaleController),
                  child: _buildLogo(),
                ),
                const SizedBox(height: 32),
                // LIAR wordmark
                ShaderMask(
                  shaderCallback: (bounds) {
                    return AppGradients.primaryGradient.createShader(bounds);
                  },
                  child: Text(
                    'LIAR',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          color: Colors.white,
                        ),
                  ),
                ),
                const SizedBox(height: 8),
                // Tagline
                Text(
                  'The Game of Bluff',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 1,
                      ),
                ),
              ],
            ),
          ),
          // Loading spinner
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Colors.transparent,
                  ),
                  backgroundColor: Colors.transparent,
                  value: null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Glow effect
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentEnd
                        .withOpacity(0.5 * _glowController.value),
                    blurRadius: 40 + (20 * _glowController.value),
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
            // Logo container
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppGradients.primaryGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentEnd.withOpacity(0.4),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '♠',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 60,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNebulaBackground() {
    return Container(
      color: AppColors.bgPrimary,
      child: Stack(
        children: [
          // Animated radial gradient blobs (nebula effect)
          Positioned(
            top: -100,
            left: -100,
            child: AnimatedBuilder(
              animation: _scaleController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(
                    20 * _scaleController.value,
                    20 * _scaleController.value,
                  ),
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accentStart.withOpacity(0.15),
                          AppColors.accentStart.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            bottom: -150,
            right: -100,
            child: AnimatedBuilder(
              animation: _glowController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(
                    -30 * _glowController.value,
                    -30 * _glowController.value,
                  ),
                  child: Container(
                    width: 400,
                    height: 400,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accentEnd.withOpacity(0.1),
                          AppColors.accentEnd.withOpacity(0.0),
                        ],
                      ),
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
}
