import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'zal_theme.dart';

/// Палитры для превью. Runtime-списки: обращение к полю const-объекта
/// не является константным выражением, поэтому `const [...]` здесь нельзя.
final List<Color> _lightSwatches = <Color>[
  ZalPalette.lightPalette.canvas,
  ZalPalette.lightPalette.paper,
  ZalPalette.lightPalette.lime,
  ZalPalette.lightPalette.sage,
  ZalPalette.lightPalette.peach,
];

final List<Color> _darkSwatches = <Color>[
  ZalPalette.darkPalette.canvas,
  ZalPalette.darkPalette.paper,
  ZalPalette.darkPalette.lime,
  ZalPalette.darkPalette.sage,
  ZalPalette.darkPalette.peach,
];

final List<Color> _systemSwatches = <Color>[
  ZalPalette.lightPalette.canvas,
  ZalPalette.darkPalette.canvas,
  ZalPalette.lightPalette.lime,
  ZalPalette.darkPalette.lime,
];

/// Круглая кнопка солнце/луна. Ставится в шапку любого экрана.
class ZalThemeToggle extends StatelessWidget {
  final double size;
  final bool onPhoto;

  const ZalThemeToggle({super.key, this.size = 42, this.onPhoto = false});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ZalThemeProvider>();
    final dark = theme.isDark;
    final fg = onPhoto ? Zal.onPhoto : Zal.ink;
    final bg = onPhoto
        ? Colors.black.withValues(alpha: .28)
        : Zal.paper;
    final border = onPhoto
        ? Colors.white.withValues(alpha: .30)
        : Zal.line;

    return Tooltip(
      message: dark ? 'Светлая тема' : 'Тёмная тема',
      child: Material(
        color: bg,
        shape: CircleBorder(side: BorderSide(color: border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            theme.toggle();
          },
          child: SizedBox(
            width: size,
            height: size,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (c, a) => RotationTransition(
                turns: Tween(begin: .62, end: 1.0).animate(a),
                child: FadeTransition(opacity: a, child: c),
              ),
              child: Icon(
                dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(dark),
                size: size * .46,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Пункт меню, открывающий шторку выбора темы.
class ZalThemeSheetTile extends StatelessWidget {
  const ZalThemeSheetTile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ZalThemeProvider>();
    final label = switch (theme.mode) {
      ZalThemeMode.light => 'Светлая',
      ZalThemeMode.dark => 'Тёмная',
      ZalThemeMode.system => 'Как в системе',
    };

    return Material(
      color: Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.pop(context, 'zal_theme');
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: Zal.sage.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  theme.isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: Zal.sage,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Тема приложения',
                        style: GoogleFonts.inter(
                            color: Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text('$label · влияет на все экраны',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                        GoogleFonts.inter(color: Zal.muted, fontSize: 10)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Zal.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Шторка выбора режима.
Future<void> showZalThemeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const _ZalThemeSheet(),
  );
}

class _ZalThemeSheet extends StatelessWidget {
  const _ZalThemeSheet();

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ZalThemeProvider>();

    return Container(
      decoration: BoxDecoration(
        color: Zal.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 10, 19, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Zal.line,
                      borderRadius: BorderRadius.circular(5)),
                ),
              ),
              const SizedBox(height: 18),
              Text('ТЕМА ПРИЛОЖЕНИЯ',
                  style: GoogleFonts.inter(
                      color: Zal.sage,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.8)),
              const SizedBox(height: 4),
              Text('Один выбор — все экраны',
                  style: GoogleFonts.manrope(
                      color: Zal.ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(
                  'Лента дня, главная, фитнес, шаги и питание переключатся вместе.',
                  style: GoogleFonts.inter(
                      color: Zal.muted, fontSize: 11, height: 1.4)),
              const SizedBox(height: 18),
              _ModeTile(
                mode: ZalThemeMode.light,
                current: theme.mode,
                icon: Icons.light_mode_rounded,
                title: 'Светлая',
                subtitle: 'Air & Paper · тёплая бумага',
                swatches: _lightSwatches,
              ),
              const SizedBox(height: 9),
              _ModeTile(
                mode: ZalThemeMode.dark,
                current: theme.mode,
                icon: Icons.dark_mode_rounded,
                title: 'Тёмная',
                subtitle: 'Forest Night · глубокий лес',
                swatches: _darkSwatches,
              ),
              const SizedBox(height: 9),
              _ModeTile(
                mode: ZalThemeMode.system,
                current: theme.mode,
                icon: Icons.brightness_auto_rounded,
                title: 'Как в системе',
                subtitle: 'Следует за настройками телефона',
                swatches: _systemSwatches,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  final ZalThemeMode mode, current;
  final IconData icon;
  final String title, subtitle;
  final List<Color> swatches;

  const _ModeTile({
    required this.mode,
    required this.current,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.swatches,
  });

  @override
  Widget build(BuildContext context) {
    final selected = mode == current;

    return Material(
      color: Zal.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          context.read<ZalThemeProvider>().setMode(mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? Zal.sage : Zal.line,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? Zal.sage.withValues(alpha: .16)
                      : Zal.paperAlt,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon,
                    color: selected ? Zal.sage : Zal.muted, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.manrope(
                            color: Zal.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style:
                        GoogleFonts.inter(color: Zal.muted, fontSize: 10)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final c in swatches)
                          Container(
                            width: 18,
                            height: 10,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              color: c,
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: Zal.line),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? Zal.sage : Colors.transparent,
                  border: Border.all(
                      color: selected ? Zal.sage : Zal.line, width: 1.6),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded,
                    size: 15, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}