import 'package:flutter/material.dart';

enum CharacterType {
  judge,
  clerk,
}

class CharacterAvatar extends StatelessWidget {
  const CharacterAvatar({
    super.key,
    required this.type,
    this.size = 80,
    this.expression = 'neutral',
  });

  final CharacterType type;
  final double size;
  final String expression; // 'neutral', 'happy', 'shocked', etc. (For future expansion)

  @override
  Widget build(BuildContext context) {
    // Placeholder logic:
    // Ideally, this would load 'assets/characters/${type.name}_$expression.png'
    // For MVP/No-Asset state, we return a cute circular avatar with an icon or letter.

    final color = type == CharacterType.judge
        ? const Color(0xFF8D5B67) // Judge Color
        : const Color(0xFF75565B); // Clerk Color

    final icon = type == CharacterType.judge
        ? Icons.gavel_rounded
        : Icons.edit_note_rounded;
        
    final label = type == CharacterType.judge ? '🐹' : '🦉';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(color: color.withOpacity(0.3), width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(fontSize: size * 0.5),
      ),
    );
  }
}
