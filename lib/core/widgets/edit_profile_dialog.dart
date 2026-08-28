import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme.dart';
import '../../services/auth_service.dart';
import '../widgets/index.dart';

/// A premium, beautiful glassmorphism dialog to edit the user's username and select a gaming avatar emoji or custom photo.
void showEditProfileDialog({
  required BuildContext context,
  required String currentUsername,
  required String currentAvatar,
}) {
  final TextEditingController nameController =
      TextEditingController(text: currentUsername);

  // List of gaming emoji avatars
  final List<String> avatars = [
    '🥷', // Ninja
    '🧙', // Wizard
    '🤖', // Robot
    '👽', // Alien
    '👻', // Ghost
    '🐉', // Dragon
    '🦊', // Fox
    '🦁', // Lion
    '☠️', // Skull
    '🪐', // Cosmos
    '🃏', // Joker
    '🎮', // Gamepad
  ];

  String selectedAvatar = currentAvatar.isNotEmpty ? currentAvatar : avatars.first;

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: SingleChildScrollView(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.bgPrimary.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.glassBorder),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentStart.withOpacity(0.15),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'EDIT PROFILE',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Icon(
                            LucideIcons.x,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Avatar Preview with Edit Overlay
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.accentStart,
                                width: 2,
                              ),
                            ),
                            child: PlayerAvatar(
                              avatarUrl: selectedAvatar,
                              username: nameController.text.trim(),
                              size: 96,
                              fontSize: 36,
                            ),
                          ),
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: () async {
                                try {
                                  final picker = ImagePicker();
                                  final XFile? image = await picker.pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 150,
                                    maxHeight: 150,
                                    imageQuality: 70,
                                  );
                                  if (image != null) {
                                    final bytes = await image.readAsBytes();
                                    final base64Image = base64Encode(bytes);
                                    setState(() {
                                      selectedAvatar = 'data:image/jpeg;base64,$base64Image';
                                    });
                                  }
                                } catch (e) {
                                  // ignore
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: AppColors.accentStart,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  LucideIcons.edit2,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Warning Disclaimer
                    const Center(
                      child: Text(
                        '* Pornographic or inappropriate photos are strictly prohibited.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Username Input Label
                    Text(
                      'USERNAME',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                    ),
                    const SizedBox(height: 8),

                    // Text Field
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: nameController,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Enter username...',
                          hintStyle: TextStyle(color: Colors.white30),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Avatar Grid Label
                    Text(
                      'SELECT PRESET AVATAR',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                    ),
                    const SizedBox(height: 12),

                    // Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 6,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: avatars.length,
                      itemBuilder: (context, index) {
                        final avatar = avatars[index];
                        final isSelected = avatar == selectedAvatar;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedAvatar = avatar;
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.accentStart.withOpacity(0.2)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.accentStart
                                    : AppColors.glassBorder,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              avatar,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppColors.glassBorder),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              'CANCEL',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PrimaryButton(
                            text: 'SAVE',
                            height: 48,
                            onPressed: () async {
                              final newName = nameController.text.trim();
                              if (newName.isEmpty) return;

                              try {
                                await AuthService().updateUserProfile({
                                  'username': newName,
                                  'avatarUrl': selectedAvatar,
                                });

                                // Also update Firebase Auth display name if possible
                                final firebaseUser = AuthService().currentUser;
                                if (firebaseUser != null && !firebaseUser.isAnonymous) {
                                  await firebaseUser.updateDisplayName(newName);
                                }
                              } catch (e) {
                                // Log or show error
                              }

                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
