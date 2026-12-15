// features/onboarding/widgets/onboarding_theme.dart
// Единая палитра онбординга + идентичность глав.
// Один источник правды: canvas/ink/линия, бренд-цвета, тёмная палитра welcome.
import 'package:flutter/material.dart';

import '../onboarding_controller.dart';

class ZalTokens {
  // Light surface
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);

  // Brand palette
  static const forest = Color(0xFF2A3B2E);
  static const lime = Color(0xFFD6E99E);
  static const sage = Color(0xFF7BA184);
  static const peach = Color(0xFFC89272);
  static const blue = Color(0xFF8CA6C9);
  static const rose = Color(0xFFD4878A);
  static const yellow = Color(0xFFC9A94E);
  static const violet = Color(0xFF9B8FCB);

  // Dark surface (welcome)
  static const night = Color(0xFF1F2E24);
  static const nightSoft = Color(0xFF283A2D);
  static const nightLine = Color(0xFF3A4D3F);
  static const cream = Color(0xFFF4F0E3);
}

/// Цвет главы — «характер» раздела. Применяется в прогрессе,
/// в счётчике шага и в акцентах.
Color chapterColor(OnboardingChapter c) {
  switch (c) {
    case OnboardingChapter.welcome:
    case OnboardingChapter.finish:
      return ZalTokens.lime;
    case OnboardingChapter.you:
      return ZalTokens.peach;
    case OnboardingChapter.work:
      return ZalTokens.forest;
    case OnboardingChapter.rhythm:
      return ZalTokens.sage;
  }
}