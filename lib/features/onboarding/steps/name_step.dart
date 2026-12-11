// features/onboarding/steps/name_step.dart
// Экран 1 · Имя: крупный ввод с живым приветствием.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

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
}

class NameStep extends StatelessWidget {
  final OnboardingController controller;

  const NameStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final name = controller.draft.name.trim();
    return OnboardingScaffold(
      controller: controller,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            // ── ЖИВОЕ ПРИВЕТСТВИЕ ──
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.15),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                name.isEmpty ? 'Привет! 👋' : 'Привет, $name! 👋',
                key: ValueKey(name.isEmpty),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                  color: _Zal.forest,
                  fontSize: 34,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.6,
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Так приложение будет обращаться к тебе',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 28),
            _NameField(controller: controller),
            const Spacer(),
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
                    'Имя можно поменять позже в профиле',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _NameField extends StatefulWidget {
  final OnboardingController controller;

  const _NameField({required this.controller});

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.controller.draft.name,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (widget.controller.canNext) {
      HapticFeedback.lightImpact();
      widget.controller.next();
    }
  }

  @override
  Widget build(BuildContext context) {
    final empty = widget.controller.draft.name.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: empty ? _Zal.line : _Zal.forest.withOpacity(.45),
              width: empty ? 1 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF344333).withOpacity(.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (v) =>
                widget.controller.update((d) => d.name = v),
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
            cursorColor: _Zal.forest,
            decoration: InputDecoration(
              hintText: 'Твоё имя',
              hintStyle: GoogleFonts.manrope(
                color: _Zal.muted.withOpacity(.6),
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
              counterText: '',
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              border: InputBorder.none,
              suffixIcon: _ctrl.text.isEmpty
                  ? null
                  : IconButton(
                onPressed: () {
                  _ctrl.clear();
                  widget.controller.update((d) => d.name = '');
                },
                icon: const Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: _Zal.muted,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Icon(
              empty ? Icons.edit_note_rounded : Icons.check_circle_rounded,
              size: 13,
              color: empty ? _Zal.muted : _Zal.sage,
            ),
            const SizedBox(width: 6),
            Text(
              empty
                  ? 'Минимум одна буква — и кнопка «Далее» оживёт'
                  : 'Отлично, запомнили',
              style: GoogleFonts.inter(
                color: empty ? _Zal.muted : _Zal.sage,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}