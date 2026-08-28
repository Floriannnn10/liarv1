import 'dart:convert';
import 'package:flutter/material.dart';
import '../../app/theme.dart';

class PlayerAvatar extends StatelessWidget {
  final String avatarUrl;
  final String username;
  final double size;
  final double fontSize;

  const PlayerAvatar({
    Key? key,
    required this.avatarUrl,
    required this.username,
    this.size = 48,
    this.fontSize = 18,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final firstLetter = username.isNotEmpty ? username[0].toUpperCase() : 'P';
    
    // Check if avatarUrl is a base64 encoded image
    if (avatarUrl.startsWith('data:image/') && avatarUrl.contains('base64,')) {
      try {
        final base64Str = avatarUrl.split('base64,')[1];
        final bytes = base64Decode(base64Str.trim());
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.memory(
              bytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          ),
        );
      } catch (e) {
        // Fallback if decoding fails
      }
    }

    // Otherwise render as emoji text or initials fallback
    final displayChar = avatarUrl.isNotEmpty ? avatarUrl : firstLetter;
    final isEmoji = avatarUrl.isNotEmpty && avatarUrl.runes.length <= 2;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.primaryGradient,
        border: Border.all(color: Colors.white24, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(
          displayChar,
          style: TextStyle(
            fontSize: isEmoji ? (size * 0.52) : fontSize,
            fontWeight: isEmoji ? FontWeight.normal : FontWeight.w900,
            color: Colors.white,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
