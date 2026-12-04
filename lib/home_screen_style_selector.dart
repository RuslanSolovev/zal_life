// home_screen_style_selector.dart
// Единый селектор стилей главного экрана.
// Превью повторяет реальный макет каждого экрана: цвета, фото, структура блоков.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zal_life/zal_nav_bar.dart';

import 'home_screen.dart';
import 'home_screen_light.dart';
import 'home_screen_chroma_light.dart';
import 'home_screen_form.dart';
import 'home_screen_signal.dart';

enum AppHomeStyle {
  darkForest(
    'Тёмный лес',
    'Forest & Canvas',
    'Глубокие тёмные тона, акцент на лайм и розу. Идеален для ночи.',
    Color(0xFF090C0B), // фон экрана
    Color(0xFFD4FF83), // главный акцент (лайм)
    Color(0xFF141A17), // бумага/карточки
    Color(0xFFF2F5EF), // чернила (текст)
    Color(0xFF89938D), // приглушённый
    Color(0xFF27312B), // линии
    Color(0xFFFF8F9B), // второй акцент (роза)
    'assets/images/nature_hero2.jpg',
  ),
  lightChroma(
    'Светлая хрома',
    'Chroma Light',
    'Полноширинное фото на всю шапку, крупная телеметрия и лаймовые плашки.',
    Color(0xFFF0EFE8),
    Color(0xFFD8F05B),
    Color(0xFFFAF9F3),
    Color(0xFF171B1C),
    Color(0xFF777D79),
    Color(0xFFD8D9D0),
    Color(0xFFFF704F),
    'assets/images/nature_hero2.jpg',
  ),
  chromaLight(
    'Хрома Лайт',
    'Chroma Light Alt',
    'Светлый экран с фото-карточкой, орбитальным индикатором и метриками.',
    Color(0xFFF0EFE8),
    Color(0xFFD8F05B),
    Color(0xFFFAF9F3),
    Color(0xFF171B1C),
    Color(0xFF777D79),
    Color(0xFFD8D9D0),
    Color(0xFF315B77),
    'assets/images/nature_hero2.jpg',
  ),
  formLight(
    'Форма Лайт',
    'Form Light',
    'Необрутализм: тёплая бумага, электрик-синий и сигнальный оранжевый.',
    Color(0xFFF1F0E9),
    Color(0xFF3155F5),
    Color(0xFFFFFEFA),
    Color(0xFF171717),
    Color(0xFF77766F),
    Color(0xFFC9C6BB),
    Color(0xFFFF593E),
    'assets/images/nature_hero2.jpg',
  ),
  signalBodyOs(
    'Сигнал',
    'Signal / Body OS',
    'Ночная лаборатория движения: индиго, лайм и живая телеметрия.',
    Color(0xFF090B11),
    Color(0xFFD4FF38),
    Color(0xFF141923),
    Color(0xFFF4F5EF),
    Color(0xFF8993A2),
    Color(0xFF303947),
    Color(0xFF626BFF),
    'assets/images/nature_hero2.jpg',
  ),
  ;

  final String displayName;
  final String subtitle;
  final String description;
  final Color bgColor;
  final Color accentColor;
  final Color paperColor;
  final Color inkColor;
  final Color mutedColor;
  final Color lineColor;
  final Color secondaryColor;
  final String heroImage;

  const AppHomeStyle(
      this.displayName,
      this.subtitle,
      this.description,
      this.bgColor,
      this.accentColor,
      this.paperColor,
      this.inkColor,
      this.mutedColor,
      this.lineColor,
      this.secondaryColor,
      this.heroImage,
      );

  String get prefsKey => 'home_screen_style';

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, name);
  }

  static Future<AppHomeStyle> load() async {
    final prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString('home_screen_style');
    if (saved != null) {
      return AppHomeStyle.values.firstWhere(
            (e) => e.name == saved,
        orElse: () => AppHomeStyle.darkForest,
      );
    }
    return AppHomeStyle.darkForest;
  }

  /// Готовый виджет сохранённого стиля — для запуска приложения.
  static Future<Widget> loadScreenWidget() async {
    final style = await load();
    return style.getScreenWidget();
  }

  Widget getScreenWidget() {
    switch (this) {
      case AppHomeStyle.darkForest:
        return const HomeScreen();
      case AppHomeStyle.lightChroma:
        return const HomeScreenLight();
      case AppHomeStyle.chromaLight:
        return const HomeScreenChromaLight();
      case AppHomeStyle.formLight:
        return const HomeScreenFormLight();
      case AppHomeStyle.signalBodyOs:
        return const HomeScreenSignal();
    }
  }
}

Future<void> showHomeScreenStyleSelector(BuildContext context) async {
  final currentStyle = await AppHomeStyle.load();

  final selectedStyle = await showModalBottomSheet<AppHomeStyle>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => _StyleSelectorSheet(currentStyle: currentStyle),
  );

  if (selectedStyle != null && selectedStyle != currentStyle) {
    await selectedStyle.save();

    if (context.mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              MainShell(
                homeScreen: selectedStyle.getScreenWidget(),
                isDark: selectedStyle == AppHomeStyle.darkForest,
              ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }
}

class _StyleSelectorSheet extends StatelessWidget {
  final AppHomeStyle currentStyle;
  const _StyleSelectorSheet({required this.currentStyle});

  @override
  Widget build(BuildContext context) {
    const canvas = Color(0xFF141A17);
    const paper = Color(0xFF1E2621);
    const ink = Color(0xFFF2F5EF);
    const muted = Color(0xFF89938D);
    const line = Color(0xFF27312B);
    const lime = Color(0xFFD4FF83);

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.82,
      decoration: const BoxDecoration(
        color: canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Выберите стиль',
                style: GoogleFonts.manrope(
                  color: ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Предпросмотр повторяет реальный макет экрана',
                style: GoogleFonts.inter(color: muted, fontSize: 11),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: AppHomeStyle.values.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final style = AppHomeStyle.values[index];
                    final isSelected = style == currentStyle;

                    return _StylePreviewCard(
                      style: style,
                      isSelected: isSelected,
                      onTap: () => Navigator.pop(context, style),
                      paper: paper,
                      ink: ink,
                      muted: muted,
                      line: line,
                      lime: lime,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StylePreviewCard extends StatelessWidget {
  final AppHomeStyle style;
  final bool isSelected;
  final VoidCallback onTap;
  final Color paper;
  final Color ink;
  final Color muted;
  final Color line;
  final Color lime;

  const _StylePreviewCard({
    required this.style,
    required this.isSelected,
    required this.onTap,
    required this.paper,
    required this.ink,
    required this.muted,
    required this.line,
    required this.lime,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? lime : line,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
              BoxShadow(
                color: lime.withOpacity(0.15),
                blurRadius: 16,
                offset: const Offset(0, 8),
              )
            ]
                : [],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Мини-макет реального экрана вместо абстрактного квадратика.
              _MiniPhonePreview(style: style),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            style.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                              color: ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: lime.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'АКТИВЕН',
                              style: GoogleFonts.inter(
                                color: lime,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      style.subtitle,
                      style: GoogleFonts.inter(
                        color: lime,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      style.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: muted,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Палитра стиля — маленькие точки реальных цветов.
                    Row(
                      children: [
                        _paletteDot(style.bgColor),
                        const SizedBox(width: 4),
                        _paletteDot(style.accentColor),
                        const SizedBox(width: 4),
                        _paletteDot(style.secondaryColor),
                        const SizedBox(width: 4),
                        _paletteDot(style.paperColor),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paletteDot(Color color) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: line, width: 1),
    ),
  );
}

// ---------------------------------------------------------------------------
// МИНИ-МАКЕТ ЭКРАНА
// Повторяет структуру реального экрана: фото-шапка, плашки, кнопки, секции.
// Это лёгкая копия макета (без провайдеров, сенсоров и SharedPreferences),
// поэтому превью не может упасть и не грузит лишнее.
// ---------------------------------------------------------------------------
class _MiniPhonePreview extends StatelessWidget {
  final AppHomeStyle style;
  const _MiniPhonePreview({required this.style});

  static const double _w = 84;
  static const double _h = 156;

  @override
  Widget build(BuildContext context) {
    final isDark = style.bgColor.computeLuminance() < 0.5;
    final frameBorder = isDark ? const Color(0xFF3A443E) : const Color(0xFFC9C6BB);

    return Container(
      width: _w,
      height: _h,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: style.bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: frameBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(child: _body()),
          // «Динамик» телефона сверху — мелочь, но добавляет реалистичности.
          Positioned(
            top: 3,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 18,
                height: 2.5,
                decoration: BoxDecoration(
                  color: style.inkColor.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    switch (style) {
      case AppHomeStyle.darkForest:
        return _darkForest();
      case AppHomeStyle.lightChroma:
        return _lightChroma();
      case AppHomeStyle.chromaLight:
        return _chromaLight();
      case AppHomeStyle.formLight:
        return _formLight();
      case AppHomeStyle.signalBodyOs:
        return _signal();
    }
  }

  // Тёмный лес: фото-шапка 260 → метрики → кнопки → секции.
  Widget _darkForest() {
    final s = style;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 56,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _photo(s.heroImage, s.paperColor),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x22000000), Color(0xD9000000)],
                  ),
                ),
              ),
              Positioned(
                top: 7, left: 5, right: 5,
                child: Row(
                  children: [
                    _bar(14, 2.5, Colors.white70),
                    const SizedBox(width: 2),
                    _dot(2.5, s.accentColor),
                    const Spacer(),
                    _dot(5, Colors.white24),
                  ],
                ),
              ),
              Positioned(
                left: 5, bottom: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(18, 2, Colors.white54),
                    const SizedBox(height: 2),
                    _bar(30, 4, Colors.white),
                    const SizedBox(height: 2),
                    _bar(22, 2, Colors.white38),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 4, 5, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _metric(s.accentColor)),
                  Container(width: 1, height: 12, color: s.lineColor),
                  Expanded(child: _metric(s.secondaryColor)),
                  Container(width: 1, height: 12, color: s.lineColor),
                  Expanded(child: _metric(const Color(0xFF8EB8FF))),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: _block(12, s.paperColor, border: s.lineColor)),
                  const SizedBox(width: 3),
                  Expanded(child: _block(12, s.accentColor)),
                ],
              ),
              const SizedBox(height: 6),
              _sectionHeader(s.accentColor),
              const SizedBox(height: 4),
              Container(
                height: 26,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [const Color(0xFF17211A), const Color(0xFF202B22)],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(20, 2.5, s.accentColor),
                    const Spacer(),
                    _block(5, s.accentColor, radius: 2),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: _block(18, s.paperColor, border: s.lineColor)),
                  const SizedBox(width: 3),
                  Expanded(child: _block(18, const Color(0xFF251D17))),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Светлая хрома: полноширинное фото на всю шапку + лаймовая плашка недели.
  Widget _lightChroma() {
    final s = style;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 72,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _photo(s.heroImage, s.inkColor),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.5, 1.0],
                    colors: [Color(0x33171B1C), Color(0x99171B1C), Color(0xF2171B1C)],
                  ),
                ),
              ),
              Positioned(
                top: 7, left: 5, right: 5,
                child: Row(
                  children: [
                    _dot(5, s.accentColor),
                    const SizedBox(width: 2),
                    _bar(14, 2, Colors.white70),
                    const Spacer(),
                    _dot(5, Colors.white24),
                  ],
                ),
              ),
              Positioned(
                left: 5, right: 5, bottom: 5,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _bar(16, 2, Colors.white54),
                          const SizedBox(height: 2),
                          _bar(30, 6, Colors.white),
                          const SizedBox(height: 2),
                          _bar(20, 2, Colors.white38),
                        ],
                      ),
                    ),
                    _ring(14, s.accentColor),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 3, 5, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 13,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: s.accentColor,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(6),
                  ),
                ),
                child: Row(
                  children: [
                    _bar(14, 3, s.inkColor),
                    const Spacer(),
                    Expanded(child: _bar(20, 2, s.inkColor.withOpacity(0.5))),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              _sectionHeader(s.secondaryColor),
              const SizedBox(height: 3),
              Container(
                height: 24,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: s.inkColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(16, 2.5, s.accentColor),
                    const Spacer(),
                    _bar(26, 3, Colors.white),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Container(
                height: 14,
                decoration: BoxDecoration(
                  color: s.paperColor,
                  border: Border(
                    top: BorderSide(color: s.inkColor, width: 0.8),
                    bottom: BorderSide(color: s.inkColor, width: 0.8),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(child: Center(child: _bar(12, 3, s.inkColor))),
                    Container(width: 1, color: s.lineColor),
                    Expanded(child: Center(child: _bar(12, 3, s.secondaryColor))),
                    Container(width: 8, color: s.secondaryColor),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              _block(14, s.paperColor, border: s.lineColor, radius: 4),
            ],
          ),
        ),
      ],
    );
  }

  // Хрома Лайт: фото-карточка со скруглениями + три метрики + синяя карточка.
  Widget _chromaLight() {
    final s = style;
    return Padding(
      padding: const EdgeInsets.fromLTRB(5, 7, 5, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFBBAAFF), Color(0xFFD8F05B)],
                  ),
                ),
              ),
              const SizedBox(width: 2),
              _bar(14, 2, s.inkColor),
              const Spacer(),
              _block(5, s.paperColor, border: s.lineColor, radius: 3),
              const SizedBox(width: 2),
              _dot(6, s.inkColor),
            ],
          ),
          const SizedBox(height: 3),
          Container(
            height: 50,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: s.inkColor,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _photo(s.heroImage, s.inkColor),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xD917152B), Color(0xA617152B), Color(0xF217152B)],
                    ),
                  ),
                ),
                Positioned(
                  top: 4, left: 4,
                  child: Row(
                    children: [
                      _dot(2.5, const Color(0xFFE9F66B)),
                      const SizedBox(width: 2),
                      _bar(12, 1.5, Colors.white60),
                    ],
                  ),
                ),
                Positioned(
                  left: 4, bottom: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bar(20, 3, Colors.white),
                      const SizedBox(height: 2),
                      _bar(14, 2, Colors.white54),
                    ],
                  ),
                ),
                Positioned(right: 4, bottom: 4, child: _ring(13, const Color(0xFFE9F66B))),
              ],
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 16,
            child: Row(
              children: [
                Expanded(flex: 5, child: _tile(s.accentColor)),
                const SizedBox(width: 2),
                Expanded(flex: 3, child: _tile(s.secondaryColor)),
                const SizedBox(width: 2),
                Expanded(flex: 3, child: _tile(const Color(0xFF39A77B))),
              ],
            ),
          ),
          const SizedBox(height: 3),
          _bar(double.infinity, 2, s.accentColor),
          const SizedBox(height: 4),
          Row(
            children: [
              _block(6, const Color(0xFFF0F6D5), radius: 2),
              const SizedBox(width: 2),
              _bar(18, 2.5, s.inkColor),
            ],
          ),
          const SizedBox(height: 3),
          _block(20, const Color(0xFF315B77), radius: 3),
        ],
      ),
    );
  }

  // Форма Лайт: постер MAKE YOUR MOVE (синий + фото), жёсткие тени, плитки.
  Widget _formLight() {
    final s = style;
    return Padding(
      padding: const EdgeInsets.fromLTRB(5, 7, 5, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(width: 6, height: 6, color: const Color(0xFFD9FF38)),
              const SizedBox(width: 2),
              _bar(14, 2, s.inkColor),
              const Spacer(),
              _block(5, s.paperColor, border: s.inkColor, radius: 0),
              const SizedBox(width: 2),
              Container(width: 6, height: 6, color: s.inkColor),
            ],
          ),
          const SizedBox(height: 3),
          // Постер со смещённой тенью — фирменная черта необрутализма.
          Stack(
            children: [
              Positioned(
                left: 2,
                top: 2,
                child: Container(
                  width: _w - 12,
                  height: 44,
                  color: s.inkColor.withOpacity(0.25),
                ),
              ),
              Container(
                height: 44,
                decoration: BoxDecoration(
                  border: Border.all(color: s.inkColor, width: 0.8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Container(
                        color: s.accentColor,
                        padding: const EdgeInsets.all(3),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _bar(18, 4, Colors.white),
                            const SizedBox(height: 1.5),
                            _bar(14, 4, const Color(0xFFD9FF38)),
                            const SizedBox(height: 1.5),
                            _bar(20, 4, Colors.white),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _photo(s.heroImage, s.inkColor),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withOpacity(0.1),
                                  Colors.black.withOpacity(0.6),
                                ],
                              ),
                            ),
                          ),
                          Center(child: _ring(12, const Color(0xFFD9FF38))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 14,
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Container(
                    color: const Color(0xFFD9FF38),
                    padding: const EdgeInsets.all(2.5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bar(10, 1.5, s.inkColor.withOpacity(0.6)),
                        const Spacer(),
                        _bar(16, 3, s.inkColor),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: 3,
                  child: Container(
                    color: s.inkColor,
                    padding: const EdgeInsets.all(2.5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bar(8, 1.5, Colors.white54),
                        const Spacer(),
                        _bar(10, 3, Colors.white),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: 3,
                  child: Container(
                    color: s.secondaryColor,
                    padding: const EdgeInsets.all(2.5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bar(8, 1.5, s.inkColor.withOpacity(0.6)),
                        const Spacer(),
                        _bar(10, 3, s.inkColor),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          _bar(double.infinity, 2, s.accentColor),
          const SizedBox(height: 4),
          Row(
            children: [
              _bar(6, 6, s.accentColor),
              const SizedBox(width: 2),
              Container(width: 1, height: 7, color: s.inkColor),
              const SizedBox(width: 2),
              _bar(18, 2.5, s.inkColor),
            ],
          ),
          const SizedBox(height: 3),
          _block(18, s.paperColor, border: s.lineColor, radius: 0),
        ],
      ),
    );
  }

  // <-- ДОБАВЛЕНО: Сигнал — тёмная лаборатория движения.
  // Повторяет реальный макет: аватар + дата-чип, MOVE / BEYOND слева,
  // орбитальный циферблат с фото справа, карточка TODAY TELEMETRY,
  // индиговая карточка сессии, плашки статистики и фото-полоса шагомера.
  Widget _signal() {
    final s = style;
    const clay = Color(0xFFFF704D);   // сигнальный оранжевый (точка на циферблате)
    const slate = Color(0xFF4DE0C1);  // бирюзовый LIVE-индикатор

    return Padding(
      padding: const EdgeInsets.fromLTRB(5, 7, 5, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Верхняя панель: лаймовый аватар, дата-чип, круглая кнопка настроек.
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: s.accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 2),
              _bar(16, 2, s.accentColor),
              const Spacer(),
              _block(5, s.bgColor, border: s.lineColor, radius: 3),
              const SizedBox(width: 2),
              _dot(6, s.paperColor),
            ],
          ),
          const SizedBox(height: 4),
          // Герой: слева MOVE / BEYOND, справа орбитальный циферблат.
          SizedBox(
            height: 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _dot(2.5, s.accentColor),
                          const SizedBox(width: 2),
                          Expanded(child: _bar(16, 1.5, s.mutedColor)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      _bar(26, 6, s.inkColor),
                      const SizedBox(height: 2),
                      _bar(30, 6, s.inkColor),
                      const SizedBox(height: 3),
                      _bar(20, 1.5, s.mutedColor),
                    ],
                  ),
                ),
                const SizedBox(width: 3),
                SizedBox(
                  width: 30,
                  height: 34,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Наклонённое внешнее кольцо.
                      Transform.rotate(
                        angle: -0.35,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: s.lineColor, width: 0.7),
                          ),
                        ),
                      ),
                      // Фото в центре, приглушённое — как на реальном экране.
                      ClipOval(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: Opacity(
                            opacity: 0.32,
                            child: _photo(s.heroImage, s.paperColor),
                          ),
                        ),
                      ),
                      // Толстое кольцо прогресса с квадратными концами.
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          value: 0.68,
                          strokeWidth: 2.5,
                          strokeCap: StrokeCap.square,
                          backgroundColor: s.paperColor,
                          valueColor: AlwaysStoppedAnimation(s.accentColor),
                        ),
                      ),
                      _bar(8, 2.5, s.accentColor),
                      Positioned(right: 0, top: 1, child: _dot(3, clay)),
                      Positioned(bottom: 0, child: _bar(12, 1.5, s.mutedColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          // TODAY TELEMETRY: шаги / тренировки / ккал + лаймовый прогресс недели.
          Container(
            height: 26,
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: s.paperColor,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: s.lineColor, width: 0.7),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _bar(18, 1.5, s.mutedColor),
                    const Spacer(),
                    _dot(2, slate),
                    const SizedBox(width: 2),
                    _bar(6, 1.5, slate),
                  ],
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: _bar(20, 4, s.inkColor)),
                    _bar(8, 3, s.inkColor),
                    Container(
                      width: 0.7,
                      height: 6,
                      color: s.lineColor,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                    ),
                    _bar(8, 3, s.inkColor),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(child: _block(2, s.accentColor, radius: 0.5)),
                    const SizedBox(width: 2),
                    _bar(8, 2, s.accentColor),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          // Подвал шапки: PERSONAL PERFORMANCE INTERFACE / V. 02.6.
          Row(
            children: [
              Expanded(child: _bar(24, 1.5, s.mutedColor)),
              _bar(8, 1.5, s.lineColor),
            ],
          ),
          const SizedBox(height: 4),
          // Секция 01: лаймовый номер + заголовок + кнопка, разделитель.
          Row(
            children: [
              _bar(6, 6, s.accentColor),
              const SizedBox(width: 2),
              _bar(18, 2.5, s.inkColor),
              const Spacer(),
              _block(5, s.bgColor, border: s.lineColor, radius: 1),
            ],
          ),
          const SizedBox(height: 3),
          Container(height: 0.7, color: s.lineColor),
          const SizedBox(height: 3),
          // Индиговая карточка сессии с тёмной кнопкой и лаймовой стрелкой.
          Container(
            height: 20,
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: s.secondaryColor,
              borderRadius: BorderRadius.circular(2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bar(16, 1.5, Colors.white70),
                const Spacer(),
                _bar(24, 3, Colors.white),
                const SizedBox(height: 2.5),
                Row(
                  children: [
                    _block(4, s.bgColor, radius: 1),
                    const SizedBox(width: 2),
                    _bar(6, 1.5, s.accentColor),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          // Плашки статистики и фото-полоса шагомера.
          Row(
            children: [
              Expanded(child: _block(10, s.paperColor, border: s.lineColor, radius: 4)),
              const SizedBox(width: 2),
              Expanded(child: _block(10, s.paperColor, border: s.lineColor, radius: 4)),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              height: 12,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _photo(s.heroImage, s.paperColor),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [s.bgColor, s.bgColor.withOpacity(0.3)],
                      ),
                    ),
                  ),
                  Positioned(left: 3, bottom: 3, child: _bar(14, 2.5, Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Универсальный макет для будущих стилей (пока нет своего превью).
  Widget _generic() {
    final s = style;
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _block(40, s.accentColor, radius: 6),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(child: _block(14, s.paperColor, border: s.lineColor)),
              const SizedBox(width: 3),
              Expanded(child: _block(14, s.paperColor, border: s.lineColor)),
            ],
          ),
          const SizedBox(height: 4),
          _block(24, s.paperColor, border: s.lineColor),
        ],
      ),
    );
  }

  // --- Кирпичики макета ---

  Widget _photo(String path, Color fallback) => Image.asset(
    path,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => ColoredBox(color: fallback),
  );

  Widget _bar(double w, double h, Color color) => Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(1),
    ),
  );

  Widget _dot(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  Widget _block(double h, Color color, {Color? border, double radius = 3}) =>
      Container(
        height: h,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: border != null ? Border.all(color: border, width: 0.7) : null,
        ),
      );

  Widget _ring(double size, Color color) => SizedBox(
    width: size,
    height: size,
    child: CircularProgressIndicator(
      value: 0.68,
      strokeWidth: 2,
      backgroundColor: Colors.white24,
      valueColor: AlwaysStoppedAnimation(color),
    ),
  );

  Widget _metric(Color accent) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bar(14, 3, style.inkColor),
        const SizedBox(height: 2),
        Row(
          children: [
            _dot(2, accent),
            const SizedBox(width: 2),
            Expanded(child: _bar(10, 1.5, style.mutedColor)),
          ],
        ),
      ],
    ),
  );

  Widget _tile(Color accent) => Container(
    padding: const EdgeInsets.all(2.5),
    decoration: BoxDecoration(
      color: style.paperColor,
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: style.lineColor, width: 0.6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _dot(3, accent),
        const Spacer(),
        _bar(12, 2.5, style.inkColor),
      ],
    ),
  );

  Widget _sectionHeader(Color accent) => Row(
    children: [
      Container(width: 2, height: 6, color: accent),
      const SizedBox(width: 2),
      _bar(20, 2.5, style.inkColor),
      const Spacer(),
      _bar(10, 2, style.mutedColor),
    ],
  );
}