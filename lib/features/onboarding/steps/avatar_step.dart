// features/onboarding/steps/avatar_step.dart
// Экран · Аватар: эмодзи-сетка + фото. Тихий халo.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);
  static const forest = Color(0xFF2A3B2E);
  static const lime = Color(0xFFD6E99E);
  static const sage = Color(0xFF7BA184);
  static const rose = Color(0xFFD4878A);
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
  String? _selectedEmoji;

  bool get _hasPhoto {
    final p = widget.controller.draft.avatarPath;
    return p != null && p.isNotEmpty && File(p).existsSync();
  }

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    HapticFeedback.selectionClick();
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 900,
        maxHeight: 900,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null || !mounted) return;

      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/profile_avatar');
      if (!await folder.exists()) await folder.create(recursive: true);
      final name = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final saved = await File(picked.path).copy('${folder.path}/$name');

      final old = widget.controller.draft.avatarPath;
      if (old != null &&
          old.startsWith(folder.path) &&
          old != saved.path) {
        try {
          await File(old).delete();
        } catch (_) {}
      }

      HapticFeedback.lightImpact();
      widget.controller.update((d) {
        d.avatarPath = saved.path;
        d.emoji = '💪';
      });
      setState(() => _selectedEmoji = null);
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

  void _selectEmoji(String emoji) {
    HapticFeedback.selectionClick();
    setState(() => _selectedEmoji = emoji);
    widget.controller.update((d) {
      d.emoji = emoji;
      d.avatarPath = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: widget.controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.9, end: 1.0),
                duration: Duration(milliseconds: reduce ? 0 : 420),
                curve: Curves.easeOutCubic,
                builder: (_, t, child) => Opacity(opacity: t, child: child),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 172,
                      height: 172,
                      decoration: BoxDecoration(
                        color: _Zal.sage.withOpacity(.06),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _hasPhoto
                              ? _Zal.sage.withOpacity(.5)
                              : _Zal.line,
                          width: 1.5,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child: _hasPhoto
                          ? Image.file(
                        File(draft.avatarPath!),
                        fit: BoxFit.cover,
                        width: 148,
                        height: 148,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => Text(
                          draft.emoji,
                          style: const TextStyle(fontSize: 64),
                        ),
                      )
                          : Text(
                        draft.emoji,
                        style: const TextStyle(fontSize: 64),
                      ),
                    ),
                    if (_hasPhoto)
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: GestureDetector(
                          onTap: _clearPhoto,
                          child: Container(
                            width: 32,
                            height: 32,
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
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 36),

            Row(
              children: [
                Expanded(
                  child: _PhotoButton(
                    icon: Icons.photo_camera_rounded,
                    label: 'Камера',
                    busy: _picking,
                    onTap: () => _pick(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PhotoButton(
                    icon: Icons.photo_library_rounded,
                    label: 'Галерея',
                    busy: _picking,
                    onTap: () => _pick(ImageSource.gallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),

            Center(
              child: Text(
                'ИЛИ СИМВОЛ',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                ),
              ),
            ),
            const SizedBox(height: 22),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: _emojis.length,
              itemBuilder: (context, index) {
                final emoji = _emojis[index];
                final selected =
                    !_hasPhoto &&
                        (draft.emoji == emoji || _selectedEmoji == emoji);
                return _EmojiTile(
                  emoji: emoji,
                  selected: selected,
                  onTap: () => _selectEmoji(emoji),
                );
              },
            ),
            const SizedBox(height: 32),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: _Zal.muted,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Можно пропустить — поставим дефолтный символ',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
                      height: 1.5,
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
}

class _PhotoButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback onTap;

  const _PhotoButton({
    required this.icon,
    required this.label,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: busy ? null : onTap,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Zal.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _Zal.muted,
                  ),
                )
              else
                Icon(icon, color: _Zal.ink, size: 18),
              const SizedBox(width: 10),
              Text(
                label,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmojiTile extends StatelessWidget {
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  const _EmojiTile({
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? _Zal.lime.withOpacity(.35) : _Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _Zal.forest.withOpacity(.4) : _Zal.line,
            width: selected ? 1.4 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          emoji,
          style: TextStyle(fontSize: selected ? 26 : 22),
        ),
      ),
    );
  }
}