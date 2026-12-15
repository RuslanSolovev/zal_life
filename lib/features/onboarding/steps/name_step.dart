// features/onboarding/steps/name_step.dart
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

class NameStep extends StatelessWidget {
  final OnboardingController controller;

  const NameStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final name = controller.draft.name.trim();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final mq = MediaQuery.of(context);

    final minContent = math.max(
      0.0,
      mq.size.height - mq.padding.top - mq.padding.bottom - 140,
    );

    return OnboardingScaffold(
      controller: controller,
      hideTitle: true,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minContent),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: reduce ? 0 : 360),
            curve: Curves.easeOutCubic,
            builder: (_, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 8 * (1 - t)),
                child: child,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _Greeting(name: name, reduce: reduce),
                const SizedBox(height: 10),
                Text(
                  'Так приложение будет обращаться к тебе',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 26),
                _NameField(controller: controller),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 13,
                        color: ZalTokens.muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Имя можно поменять позже в профиле',
                        style: GoogleFonts.inter(
                          color: ZalTokens.muted,
                          fontSize: 10.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ПРИВЕТСТВИЕ — с посимвольным появлением имени
// ============================================================
class _Greeting extends StatelessWidget {
  final String name;
  final bool reduce;

  const _Greeting({required this.name, required this.reduce});

  TextStyle get _big => GoogleFonts.manrope(
    color: ZalTokens.ink,
    fontSize: 34,
    height: 1.05,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.4,
  );

  @override
  Widget build(BuildContext context) {
    final empty = name.isEmpty;
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduce ? 0 : 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .10),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: [
          ...previous,
          if (current != null) current,
        ],
      ),
      child: empty
          ? Text(
        'Привет 👋',
        key: const ValueKey('empty'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _big,
      )
          : Column(
        key: const ValueKey('named'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Привет,', style: _big),
          const SizedBox(height: 8),
          AnimatedSize(
            duration: Duration(milliseconds: reduce ? 0 : 200),
            alignment: Alignment.centerLeft,
            curve: Curves.easeOutCubic,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: ZalTokens.lime,
                borderRadius: BorderRadius.circular(8),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < name.length; i++)
                      _AnimatedChar(
                        key: ValueKey(
                          'c${i}_${name.codeUnitAt(i)}',
                        ),
                        char: name[i],
                        style: _big.copyWith(fontSize: 32),
                        delayMs: reduce ? 0 : (i * 14).clamp(0, 70),
                      ),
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

// ── Один анимированный символ ──
class _AnimatedChar extends StatefulWidget {
  final String char;
  final TextStyle style;
  final int delayMs;

  const _AnimatedChar({
    super.key,
    required this.char,
    required this.style,
    required this.delayMs,
  });

  @override
  State<_AnimatedChar> createState() => _AnimatedCharState();
}

class _AnimatedCharState extends State<_AnimatedChar> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      opacity: _visible ? 1 : 0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        offset: _visible ? Offset.zero : const Offset(0, 0.18),
        child: Text(widget.char, style: widget.style),
      ),
    );
  }
}

// ============================================================
// ПОЛЕ ИМЕНИ
// ============================================================
class _NameField extends StatefulWidget {
  final OnboardingController controller;

  const _NameField({required this.controller});

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.controller.draft.name);
    _focus = FocusNode();
    _ctrl.addListener(_onCtrlChanged);
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant _NameField old) {
    super.didUpdateWidget(old);
    final draftName = widget.controller.draft.name;
    if (!_focus.hasFocus && draftName != _ctrl.text) {
      _ctrl.value = TextEditingValue(
        text: draftName,
        selection: TextSelection.collapsed(offset: draftName.length),
      );
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onCtrlChanged);
    _focus.removeListener(_onFocusChanged);
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onCtrlChanged() {
    if (mounted) setState(() {});
  }

  void _onFocusChanged() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (widget.controller.canNext) {
      HapticFeedback.lightImpact();
      widget.controller.next();
    }
  }

  void _clear() {
    HapticFeedback.selectionClick();
    _ctrl.clear();
    widget.controller.update((d) => d.name = '');
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final raw = _ctrl.text;
    final empty = raw.trim().isEmpty;

    final borderColor =
    _focused ? ZalTokens.ink.withOpacity(.55) : ZalTokens.line;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'ИМЯ',
              style: GoogleFonts.inter(
                color: ZalTokens.muted,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.8,
              ),
            ),
            const Spacer(),
            AnimatedOpacity(
              duration: Duration(milliseconds: reduce ? 0 : 180),
              opacity: raw.isEmpty ? 0 : 1,
              child: Text(
                '${raw.characters.length}/30',
                style: GoogleFonts.inter(
                  color: ZalTokens.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: Duration(milliseconds: reduce ? 0 : 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: ZalTokens.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: _focused ? 1.4 : 1,
            ),
          ),
          child: TextField(
            controller: _ctrl,
            focusNode: _focus,
            autofocus: false,
            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            keyboardAppearance: Brightness.light,
            enableSuggestions: false,
            autocorrect: false,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'^\s+')),
            ],
            onSubmitted: (_) => _submit(),
            onChanged: (v) => widget.controller.update((d) => d.name = v),
            style: GoogleFonts.manrope(
              color: ZalTokens.ink,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -.4,
            ),
            cursorColor: ZalTokens.forest,
            cursorWidth: 2,
            cursorRadius: const Radius.circular(2),
            decoration: InputDecoration(
              hintText: 'Твоё имя',
              hintStyle: GoogleFonts.manrope(
                color: ZalTokens.muted.withOpacity(.45),
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
              ),
              counterText: '',
              filled: true,
              fillColor: Colors.transparent,
              contentPadding:
              const EdgeInsets.fromLTRB(18, 18, 12, 18),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              suffixIcon: AnimatedScale(
                duration: Duration(milliseconds: reduce ? 0 : 200),
                curve: Curves.easeOutCubic,
                scale: raw.isEmpty ? 0 : 1,
                child: AnimatedOpacity(
                  duration: Duration(milliseconds: reduce ? 0 : 140),
                  opacity: raw.isEmpty ? 0 : 1,
                  child: IconButton(
                    onPressed: raw.isEmpty ? null : _clear,
                    splashRadius: 18,
                    tooltip: 'Очистить',
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: ZalTokens.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: reduce ? 0 : 200),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: child,
                ),
                child: Text(
                  empty ? 'Как тебя зовут?' : 'Приятно познакомиться',
                  key: ValueKey(empty),
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            _AvatarPreview(controller: widget.controller),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// ПРЕВЬЮ АВАТАРА
// ============================================================
class _AvatarPreview extends StatelessWidget {
  final OnboardingController controller;

  const _AvatarPreview({required this.controller});

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    final path = draft.avatarPath;
    final hasPhoto =
        path != null && path.isNotEmpty && File(path).existsSync();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: ZalTokens.paper,
        shape: BoxShape.circle,
        border: Border.all(
          color: hasPhoto
              ? ZalTokens.sage.withOpacity(.5)
              : ZalTokens.line,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasPhoto
          ? Image.file(
        File(path),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) =>
            Text(draft.emoji, style: const TextStyle(fontSize: 16)),
      )
          : Text(draft.emoji, style: const TextStyle(fontSize: 16)),
    );
  }
}