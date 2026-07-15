import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../services/auth_service.dart';

/// Authentication screen with login/signup tabs, glass inputs, and social buttons.
class AuthScreen extends StatefulWidget {
  const AuthScreen({Key? key}) : super(key: key);

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          // Nebula background
          Positioned.fill(
            child: _buildNebulaBackground(),
          ),
          // Main content
          SafeArea(
            child: Column(
              children: [
                // Header with logo
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppGradients.primaryGradient,
                          boxShadow: AppShadows.neonGlow,
                        ),
                        child: Center(
                          child: Text(
                            '♠',
                            style: Theme.of(context)
                                .textTheme
                                .displayLarge
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontSize: 32,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Welcome to LIAR',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
                // Tab bar – clean pill segmented control
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _SegmentedTab(
                    controller: _tabController,
                    labels: const ['LOGIN', 'SIGN UP'],
                  ),
                ),
                const SizedBox(height: 24),
                // Tab content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildLoginTab(),
                      _buildSignupTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          GlassCard(
            child: TextField(
              controller: _emailController,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Email',
                hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                border: InputBorder.none,
                prefixIcon: const Icon(
                  LucideIcons.mail,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: TextField(
              controller: _passwordController,
              obscureText: true,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Password',
                hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                border: InputBorder.none,
                prefixIcon: const Icon(
                  LucideIcons.lock,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              text: 'LOGIN',
              isLoading: _isLoading,
              onPressed: () async {
                final email = _emailController.text.trim();
                final password = _passwordController.text.trim();
                if (email.isEmpty || password.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill in all fields.')),
                  );
                  return;
                }
                setState(() => _isLoading = true);
                try {
                  await AuthService().login(
                    email: email,
                    password: password,
                  );
                  if (mounted) context.go('/home');
                } on FirebaseAuthException catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(AuthService.friendlyError(e)),
                        backgroundColor: AppColors.dangerStart,
                      ),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _isLoading = false);
                }
              },
            ),
          ),
          const SizedBox(height: 24),
          _buildSocialButtons(),
        ],
      ),
    );
  }

  Widget _buildSignupTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          GlassCard(
            child: TextField(
              controller: _nameController,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Full Name',
                hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                border: InputBorder.none,
                prefixIcon: const Icon(
                  LucideIcons.user,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: TextField(
              controller: _emailController,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Email',
                hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                border: InputBorder.none,
                prefixIcon: const Icon(
                  LucideIcons.mail,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: TextField(
              controller: _passwordController,
              obscureText: true,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Password',
                hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                border: InputBorder.none,
                prefixIcon: const Icon(
                  LucideIcons.lock,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              text: 'SIGN UP',
              isLoading: _isLoading,
              onPressed: () async {
                final name = _nameController.text.trim();
                final email = _emailController.text.trim();
                final password = _passwordController.text.trim();
                if (name.isEmpty || email.isEmpty || password.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill in all fields.')),
                  );
                  return;
                }
                setState(() => _isLoading = true);
                try {
                  await AuthService().register(
                    email: email,
                    password: password,
                    username: name,
                  );
                  if (mounted) context.go('/home');
                } on FirebaseAuthException catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(AuthService.friendlyError(e)),
                        backgroundColor: AppColors.dangerStart,
                      ),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _isLoading = false);
                }
              },
            ),
          ),
          const SizedBox(height: 24),
          _buildSocialButtons(),
        ],
      ),
    );
  }

  Widget _buildSocialButtons() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Divider(
                color: AppColors.textSecondary.withOpacity(0.2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or continue with',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ),
            Expanded(
              child: Divider(
                color: AppColors.textSecondary.withOpacity(0.2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            // Google button
            Expanded(
              child: _SocialButton(
                label: 'Google',
                icon: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CustomPaint(
                    painter: _GoogleLogoPainter(),
                  ),
                ),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2B5EE8), Color(0xFF1A73E8)],
                ),
                onPressed: () {},
              ),
            ),
            const SizedBox(width: 12),
            // Apple button
            Expanded(
              child: _SocialButton(
                label: 'Apple',
                icon: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CustomPaint(
                    painter: _AppleLogoPainter(),
                  ),
                ),
                gradient: const LinearGradient(
                  colors: [Color(0xFF555555), Color(0xFF1A1A1A)],
                ),
                onPressed: () {},
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNebulaBackground() {
    return Container(
      color: AppColors.bgPrimary,
      child: Stack(
        children: [
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentStart.withOpacity(0.1),
                    AppColors.accentStart.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            right: -100,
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
          ),
        ],
      ),
    );
  }
}

/// Clean pill-shaped segmented tab control with animated sliding indicator.
class _SegmentedTab extends StatefulWidget {
  final TabController controller;
  final List<String> labels;

  const _SegmentedTab({
    required this.controller,
    required this.labels,
  });

  @override
  State<_SegmentedTab> createState() => _SegmentedTabState();
}

class _SegmentedTabState extends State<_SegmentedTab> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTabChange);
  }

  void _onTabChange() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_onTabChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.controller.index;
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.glassBorder,
          width: 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = (constraints.maxWidth - 8) / widget.labels.length;
          return Stack(
            children: [
              // Sliding pill indicator
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                left: selectedIndex * tabWidth,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppGradients.primaryGradient,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentStart.withOpacity(0.35),
                        blurRadius: 10,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                ),
              ),
              // Tab labels
              Row(
                children: List.generate(
                  widget.labels.length,
                  (i) => Expanded(
                    child: GestureDetector(
                      onTap: () => widget.controller.animateTo(i),
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: i == selectedIndex
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                    fontWeight: i == selectedIndex
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    letterSpacing: 1.0,
                                  ) ??
                              const TextStyle(),
                          child: Text(widget.labels[i]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Full-width social login button with gradient background and brand icon.
class _SocialButton extends StatefulWidget {
  final String label;
  final Widget icon;
  final LinearGradient gradient;
  final VoidCallback onPressed;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.gradient,
    required this.onPressed,
  });

  @override
  State<_SocialButton> createState() => _SocialButtonState();
}

class _SocialButtonState extends State<_SocialButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(13),
            boxShadow: [
              BoxShadow(
                color: widget.gradient.colors.first.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              widget.icon,
              const SizedBox(width: 10),
              Text(
                widget.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints the authentic 4-color Google 'G' ring logo.
class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;
    final paint = Paint()..style = PaintingStyle.fill;

    // Colored arc segments (Blue, Red, Yellow, Green)
    final segs = [
      (0.0,   90.0,  const Color(0xFF4285F4)),
      (90.0,  90.0,  const Color(0xFFEA4335)),
      (180.0, 90.0,  const Color(0xFFFBBC05)),
      (270.0, 90.0,  const Color(0xFF34A853)),
    ];
    for (final s in segs) {
      paint.color = s.$3;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        s.$1 * math.pi / 180,
        s.$2 * math.pi / 180,
        true,
        paint,
      );
    }

    // White inner ring
    paint.color = Colors.white;
    canvas.drawCircle(Offset(cx, cy), r * 0.55, paint);

    // Blue crossbar (right side of G)
    paint.color = const Color(0xFF4285F4);
    canvas.drawRect(
      Rect.fromLTRB(cx, cy - r * 0.20, cx + r + 1, cy + r * 0.20),
      paint,
    );

    // White center hole
    paint.color = Colors.white;
    canvas.drawCircle(Offset(cx, cy), r * 0.42, paint);
  }

  @override
  bool shouldRepaint(_GoogleLogoPainter old) => false;
}

/// Paints a clean Apple logo silhouette in white.
class _AppleLogoPainter extends CustomPainter {
  const _AppleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Apple body
    final body = Path();
    body.moveTo(w * 0.50, h * 0.28);
    body.cubicTo(w * 0.67, h * 0.28, w * 0.83, h * 0.40, w * 0.83, h * 0.60);
    body.cubicTo(w * 0.83, h * 0.80, w * 0.67, h * 0.95, w * 0.50, h * 0.95);
    body.cubicTo(w * 0.33, h * 0.95, w * 0.17, h * 0.80, w * 0.17, h * 0.60);
    body.cubicTo(w * 0.17, h * 0.40, w * 0.33, h * 0.28, w * 0.50, h * 0.28);
    body.close();
    canvas.drawPath(body, paint);

    // Leaf / stem
    final leaf = Path();
    leaf.moveTo(w * 0.50, h * 0.28);
    leaf.cubicTo(w * 0.52, h * 0.12, w * 0.67, h * 0.05, w * 0.72, h * 0.09);
    leaf.cubicTo(w * 0.63, h * 0.14, w * 0.54, h * 0.20, w * 0.50, h * 0.28);
    leaf.close();
    canvas.drawPath(leaf, paint);

    // Bite (removes right side chunk)
    final bite = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.80, h * 0.50), w * 0.20, bite);
  }

  @override
  bool shouldRepaint(_AppleLogoPainter old) => false;
}
