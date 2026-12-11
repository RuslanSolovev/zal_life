// features/onboarding/steps/avatar_step.dart
// Экран 2 · Аватар: эмодзи-сетка + фото (камера/галерея).
// Фото копируется в documents/profile_avatar — переживает очистку кэша.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const rose = Color(0xFFD77D82);
  static const blue = Color(0xFF7296C6);
}

const _emojis = [
  '💪', '🏋️', '🏃', '🧘', '🚴', '🤸',
  '🥊', '🏊', '🔥', '⚡', '🦁', '🐺',
  '🦅', '👑', '🎯', '🌱', '🌿', '🍃',
  '⭐', '✨', '🎨', '🎸', '🧠', '💎',
];

class AvatarStep extends StatefulWidget {
  final OnboardingController controller;

  const AvatarStep({super.key, required this.controller});

  @override
  State<AvatarStep> createState() => _AvatarStepState();
}

class _AvatarStepState extends State<AvatarStep> {
  bool _picking = false;

  bool get _hasPhoto {
    final p = widget.controller.draft.avatarPath;
    return p != null && p.isNotEmpty && File(p).existsSync();
  }

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 900,
        maxHeight: 900,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null || !mounted) return;

      // Кэш image_picker чистится ОС — сохраняем в documents.
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/profile_avatar');
      if (!await folder.exists()) await folder.create(recursive: true);
      final name = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final saved = await File(picked.path).copy('${folder.path}/$name');

      // Старый файл аватара больше не нужен.
      final old = widget.controller.draft.avatarPath;
      if (old != null &&
          old.startsWith(folder.path) &&
          old != saved.path) {
        try {
          await File(old).delete();
        } catch (_) {}
      }

      HapticFeedback.mediumImpact();
      widget.controller.update((d) {
        d.avatarPath = saved.path;
        d.emoji = '💪';
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'Не удалось открыть камеру'
                : 'Не удалось открыть галерею',
            style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12),
          ),
          backgroundColor: _Zal.paper,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _clearPhoto() {
    HapticFeedback.selectionClick();
    widget.controller.update((d) => d.avatarPath = null);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.controller.draft;
    return OnboardingScaffold(
      controller: widget.controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            // ── КРУГ АВATАРА ──
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      color: _Zal.paper,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _Zal.sage.withOpacity(.55),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF344333).withOpacity(.08),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: _hasPhoto
                        ? Image.file(
                      File(draft.avatarPath!),
                      fit: BoxFit.cover,
                      width: 132,
                      height: 132,
                      errorBuilder: (_, __, ___) => Text(
                        draft.emoji,
                        style: const TextStyle(fontSize: 58),
                      ),
                    )
                        : Text(
                      draft.emoji,
                      style: const TextStyle(fontSize: 58),
                    ),
                  ),
                  if (_hasPhoto)
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: GestureDetector(
                        onTap: _clearPhoto,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _Zal.rose,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _Zal.canvas,
                              width: 3,
                            ),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            // ── ФОТО: КАМЕРА / ГАЛЕРЕЯ ──
            Row(
              children: [
                Expanded(
                  child: _actionTile(
                    icon: Icons.photo_camera_rounded,
                    label: 'Камера',
                    color: _Zal.sage,
                    busy: _picking,
                    onTap: () => _pick(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _actionTile(
                    icon: Icons.photo_library_rounded,
                    label: 'Галерея',
                    color: _Zal.blue,
                    busy: _picking,
                    onTap: () => _pick(ImageSource.gallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            // ── ИЛИ ЭМОДЗИ ──
            Row(
              children: [
                Text(
                  'ИЛИ ВЫБЕРИ СИМВОЛ',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Container(height: 1, color: _Zal.line)),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: _emojis.map((e) {
                final selected = !_hasPhoto && draft.emoji == e;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.controller.update((d) {
                      d.emoji = e;
                      d.avatarPath = null;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: selected
                          ? _Zal.sage.withOpacity(.16)
                          : _Zal.paper,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: selected ? _Zal.sage : _Zal.line,
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(e, style: const TextStyle(fontSize: 22)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: _Zal.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Можно пропустить — поставим дефолтный символ',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String label,
    required Color color,
    required bool busy,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: busy ? null : onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Zal.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _Zal.sage,
                  ),
                )
              else
                Icon(icon, color: color, size: 19),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}