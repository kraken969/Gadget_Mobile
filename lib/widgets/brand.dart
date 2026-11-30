import 'package:flutter/material.dart';

import '../auth.dart';

/// Brand mark: "GM" on the purple gradient.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8B5CF6), Color(0xFF4F46E5)],
        ),
      ),
      child: Text('GM',
          semanticsLabel: 'Gadget Mobile',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.4)),
    );
  }
}

/// Round purple avatar showing the user's initial (or a person glyph for guests).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.size = 40});
  final AppUser? user;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
        ),
      ),
      child: user == null
          ? Icon(Icons.person_rounded, color: Colors.white, size: size * 0.55)
          : Text(user!.initial,
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.42)),
    );
  }
}
