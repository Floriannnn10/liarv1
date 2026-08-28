import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../services/audio_service.dart';
import '../../services/auth_service.dart';
import '../../core/widgets/edit_profile_dialog.dart';

/// Settings screen with profile edit, preferences, and account options.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _soundEnabled = true;
  late bool _musicEnabled;
  bool _vibrationEnabled = true;
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'english';

  @override
  void initState() {
    super.initState();
    AudioService().playLobby();
    _musicEnabled = AudioService().isMusicEnabled;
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(
                        icon: LucideIcons.arrowLeft,
                        size: 40,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
                      ),
                      Text(
                        'SETTINGS',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                  const SizedBox(height: 32),
                  // Profile section
                  _buildSectionTitle(context, 'Profile'),
                  const SizedBox(height: 16),
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: AuthService().getUserProfileStream() ?? const Stream.empty(),
                    builder: (context, snapshot) {
                      final userDoc = snapshot.data?.data();
                      final username = userDoc?['username'] ?? (AuthService().isGuest ? 'Guest' : 'Player');
                      final avatarUrl = userDoc?['avatarUrl'] ?? '';
                      final firstLetter = username.isNotEmpty ? username[0].toUpperCase() : 'P';

                      return GlassCard(
                        child: Row(
                          children: [
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                Avatar(
                                  size: AppSizes.avatarLarge,
                                  isOnline: true,
                                  showGradientRing: true,
                                  imagePath: null,
                                  initials: avatarUrl.isNotEmpty ? avatarUrl : firstLetter,
                                ),
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppGradients.primaryGradient,
                                    boxShadow: AppShadows.neonGlow,
                                  ),
                                  child: Icon(
                                    LucideIcons.camera,
                                    color: AppColors.textPrimary,
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    username,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    height: 32,
                                    child: PrimaryButton(
                                      text: 'EDIT',
                                      onPressed: () {
                                        showEditProfileDialog(
                                          context: context,
                                          currentUsername: username,
                                          currentAvatar: avatarUrl.isNotEmpty ? avatarUrl : '🥷',
                                        );
                                      },
                                      height: 32,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                  ),
                  const SizedBox(height: 32),
                  // Audio section
                  _buildSectionTitle(context, 'Audio & Haptics'),
                  const SizedBox(height: 16),
                  _buildToggleSetting(
                    context,
                    'Sound Effects',
                    _soundEnabled,
                    (value) => setState(() => _soundEnabled = value),
                  ),
                  const SizedBox(height: 12),
                  _buildToggleSetting(
                    context,
                    'Music',
                    _musicEnabled,
                    (value) {
                      setState(() => _musicEnabled = value);
                      AudioService().setMusicEnabled(value);
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildToggleSetting(
                    context,
                    'Vibration',
                    _vibrationEnabled,
                    (value) => setState(() => _vibrationEnabled = value),
                  ),
                  const SizedBox(height: 32),
                  // Notifications section
                  _buildSectionTitle(context, 'Notifications'),
                  const SizedBox(height: 16),
                  _buildToggleSetting(
                    context,
                    'Enable Notifications',
                    _notificationsEnabled,
                    (value) => setState(() => _notificationsEnabled = value),
                  ),
                  const SizedBox(height: 32),
                  // Language section
                  _buildSectionTitle(context, 'Preferences'),
                  const SizedBox(height: 16),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Language',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedLanguage,
                            isExpanded: true,
                            dropdownColor: AppColors.bgSecondary,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                            items: const [
                              DropdownMenuItem(
                                value: 'english',
                                child: Text('English'),
                              ),
                              DropdownMenuItem(
                                value: 'spanish',
                                child: Text('Español'),
                              ),
                              DropdownMenuItem(
                                value: 'french',
                                child: Text('Français'),
                              ),
                              DropdownMenuItem(
                                value: 'german',
                                child: Text('Deutsch'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedLanguage = value);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Account section
                  _buildSectionTitle(context, 'Account'),
                  const SizedBox(height: 16),
                  GlassCard(
                    onTap: () {
                      context.push('/customization');
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Cards & Themes Customization',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Icon(
                          LucideIcons.palette,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.bgSecondary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          title: Row(
                            children: [
                              const Icon(LucideIcons.shieldCheck, color: AppColors.cyan),
                              const SizedBox(width: 8),
                              Text('Privacy & Security', style: Theme.of(context).textTheme.titleMedium),
                            ],
                          ),
                          content: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Politique de Confidentialité et Protection des Données',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'LIAR protège vos données personnelles. Nous collectons uniquement votre pseudonyme, adresse e-mail et vos statistiques de jeu pour assurer le fonctionnement du matchmaking et des classements.',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Sécurité des Paiements',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tous les achats de gemmes sont sécurisés et traités par Apple App Store / Google Play Store. Aucune donnée bancaire n\'est conservée sur nos serveurs.',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Vos Droits (RGPD / CCPA)',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Conformément aux directives App Store & Play Store, vous pouvez demander la suppression définitive de votre compte et de toutes vos données à tout moment via le bouton "Supprimer mon compte".',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Fermer'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Privacy & Security',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Icon(
                          LucideIcons.chevronRight,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.bgSecondary,
                          title: Text('Logout', style: Theme.of(context).textTheme.titleMedium),
                          content: Text('Are you sure you want to logout?',
                              style: Theme.of(context).textTheme.bodyMedium),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () async {
                                Navigator.pop(ctx);
                                await AuthService().logout();
                                if (context.mounted) {
                                  context.go('/auth');
                                }
                              },
                              child: Text('Logout',
                                  style: TextStyle(color: AppColors.dangerStart)),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Center(
                      child: Text(
                        'LOGOUT',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Delete Account Card (Mandatory App Store Guideline 5.1.1(v) & Play Store Policy)
                  GlassCard(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.bgSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                          ),
                          title: const Row(
                            children: [
                              Icon(LucideIcons.alertTriangle, color: Color(0xFFEF4444)),
                              SizedBox(width: 8),
                              Text('Supprimer mon compte', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                          content: const Text(
                            'ATTENTION : Cette action est irréversible.\n\nToutes vos gemmes, pièces, statistiques de jeu et liste d\'amis seront définitivement supprimées.\n\nVoulez-vous vraiment continuer ?',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Annuler', style: TextStyle(color: Colors.white70)),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEF4444),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () async {
                                Navigator.pop(ctx);
                                try {
                                  await AuthService().deleteAccount();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Votre compte a été supprimé avec succès.'),
                                        backgroundColor: Color(0xFF10B981),
                                      ),
                                    );
                                    context.go('/auth');
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(e.toString().replaceAll('Exception: ', '')),
                                        backgroundColor: const Color(0xFFEF4444),
                                      ),
                                    );
                                  }
                                }
                              },
                              child: const Text('SUPPRIMER', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Center(
                      child: Text(
                        'SUPPRIMER MON COMPTE',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(
                              color: const Color(0xFFEF4444),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // App info
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'LIAR v1.0.0',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'The Game of Bluff',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.textSecondary.withOpacity(0.5),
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
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
    );
  }

  Widget _buildToggleSetting(
    BuildContext context,
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return GlassCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          _buildCustomToggle(value, onChanged),
        ],
      ),
    );
  }

  Widget _buildCustomToggle(bool value, ValueChanged<bool> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: 48,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: value ? AppColors.accentEnd : AppColors.surface,
          border: Border.all(
            color: value
                ? AppColors.accentEnd
                : AppColors.textSecondary.withOpacity(0.3),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AnimatedAlign(
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            duration: const Duration(milliseconds: 200),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNebulaBackground() {
    return Container(
      color: AppColors.bgPrimary,
      child: Stack(
        children: [
          Positioned(
            top: 100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentStart.withOpacity(0.08),
                    AppColors.accentStart.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 200,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentEnd.withOpacity(0.06),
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
