// Единый механизм фона шапки: своё изображение для светлой и тёмной темы,
// раздельное хранение, живой отклик на переключение темы, общий пикер.
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'zal_theme.dart';

@immutable
class ZalHeroBackgroundSpec {
  final String prefsPrefix;
  final String lightDefault;
  final String darkDefault;
  final List<String> assets;
  final Map<String, String> labels;
  final String title;

  const ZalHeroBackgroundSpec({
    required this.prefsPrefix,
    required this.lightDefault,
    required this.darkDefault,
    required this.assets,
    required this.labels,
    required this.title,
  });

  String get lightKey => '${prefsPrefix}_light';
  String get darkKey => '${prefsPrefix}_dark';
  String get legacyKey => prefsPrefix;

  String label(String path) => labels[path] ?? 'Свой фон';
}

class ZalHeroBackgroundController extends ChangeNotifier {
  final ZalHeroBackgroundSpec spec;

  String? _light;
  String? _dark;
  bool _loaded = false;

  ZalHeroBackgroundController(this.spec);

  bool get isLoaded => _loaded;
  String? get lightOverride => _light;
  String? get darkOverride => _dark;

  /// Активный фон зависит от текущей темы.
  String resolve(bool isDark) => isDark
      ? (_dark ?? spec.darkDefault)
      : (_light ?? spec.lightDefault);

  bool isDefault(bool isDark) =>
      (isDark ? _dark : _light) == null;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(spec.legacyKey);
    final light = prefs.getString(spec.lightKey) ?? legacy;
    final dark = prefs.getString(spec.darkKey);
    _light = (light != null && light.isNotEmpty) ? light : null;
    _dark = (dark != null && dark.isNotEmpty) ? dark : null;
    _loaded = true;
    notifyListeners();
  }

  Future<void> save(String path, bool isDark) async {
    if (isDark) {
      _dark = path;
    } else {
      _light = path;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(isDark ? spec.darkKey : spec.lightKey, path);
  }

  Future<void> reset(bool isDark) async {
    if (isDark) {
      _dark = null;
    } else {
      _light = null;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(isDark ? spec.darkKey : spec.lightKey);
    if (!isDark) await prefs.remove(spec.legacyKey);
  }
}

Future<void> showZalHeroBackgroundPicker(
    BuildContext context,
    ZalHeroBackgroundController controller,
    ) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _ZalHeroBackgroundPicker(controller: controller),
  );
}

class _ZalHeroBackgroundPicker extends StatefulWidget {
  final ZalHeroBackgroundController controller;
  const _ZalHeroBackgroundPicker({required this.controller});

  @override
  State<_ZalHeroBackgroundPicker> createState() =>
      _ZalHeroBackgroundPickerState();
}

class _ZalHeroBackgroundPickerState extends State<_ZalHeroBackgroundPicker> {
  late bool _editDark;

  @override
  void initState() {
    super.initState();
    _editDark = Zal.isDark;
  }

  ZalHeroBackgroundSpec get spec => widget.controller.spec;

  @override
  Widget build(BuildContext context) {
    final active = widget.controller.resolve(_editDark);
    final isDefault = widget.controller.isDefault(_editDark);

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.86,
      decoration: BoxDecoration(
        color: Zal.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 10, 19, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Zal.line,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                spec.title,
                style: GoogleFonts.manrope(
                  color: Zal.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.6,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Светлая и тёмная тема хранят свой фон отдельно.',
                style: GoogleFonts.inter(
                  color: Zal.muted,
                  fontSize: 10.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  _themeTab(false, Icons.light_mode_rounded, 'Светлая'),
                  const SizedBox(width: 8),
                  _themeTab(true, Icons.dark_mode_rounded, 'Тёмная'),
                  const Spacer(),
                  if (!isDefault)
                    Material(
                      color: Zal.paper,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.controller.reset(_editDark);
                          setState(() {});
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Zal.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.restart_alt_rounded,
                                  size: 13, color: Zal.muted),
                              const SizedBox(width: 5),
                              Text(
                                'Сброс',
                                style: GoogleFonts.inter(
                                  color: Zal.muted,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Zal.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Zal.line),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: SizedBox(
                        width: 46,
                        height: 34,
                        child: _ZalHeroThumb(path: active),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _editDark ? 'ФОН ТЁМНОЙ ТЕМЫ' : 'ФОН СВЕТЛОЙ ТЕМЫ',
                            style: GoogleFonts.inter(
                              color: Zal.sage,
                              fontSize: 7.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            spec.label(active),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                              color: Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDefault
                            ? Zal.paperAlt
                            : Zal.lime.withOpacity(.28),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isDefault ? 'ПО УМОЛЧАНИЮ' : 'ВЫБРАН',
                        style: GoogleFonts.inter(
                          color: isDefault ? Zal.muted : Zal.sage,
                          fontSize: 7,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              Expanded(
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 14),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: spec.assets.length,
                  itemBuilder: (context, index) {
                    final path = spec.assets[index];
                    final selected = path == active;
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.controller.save(path, _editDark);
                        setState(() {});
                      },
                      borderRadius: BorderRadius.circular(15),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _ZalHeroThumb(path: path),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Color(0xB9000000),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 8,
                              right: 6,
                              bottom: 8,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      spec.label(path),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    Icon(Icons.check_circle_rounded,
                                        color: Zal.lime, size: 15),
                                ],
                              ),
                            ),
                            if (selected)
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: Zal.sage, width: 3),
                                    borderRadius:
                                    BorderRadius.circular(15),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: Zal.lime,
                    foregroundColor: Zal.forest,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    'ГОТОВО',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeTab(bool dark, IconData icon, String label) {
    final selected = _editDark == dark;
    return Material(
      color: selected ? Zal.forest : Zal.paper,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _editDark = dark);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding:
          const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? Zal.forest : Zal.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: selected ? Zal.lime : Zal.muted),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.inter(
                  color: selected ? Zal.lime : Zal.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZalHeroThumb extends StatelessWidget {
  final String path;
  const _ZalHeroThumb({required this.path});

  @override
  Widget build(BuildContext context) {
    Widget fallback() => ColoredBox(color: Zal.forest);
    if (path.isEmpty) return fallback();
    if (path.startsWith('assets/')) {
      return Image.asset(path,
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback());
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: path,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback(),
        errorWidget: (_, __, ___) => fallback(),
      );
    }
    return Image.file(File(path),
        fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback());
  }
}