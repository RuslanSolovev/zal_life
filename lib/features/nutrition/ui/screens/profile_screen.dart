
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileResult {
  final String name;
  final String emoji;
  final String? imagePath;

  const ProfileResult({
    required this.name,
    required this.emoji,
    this.imagePath,
  });
}

class _P {
  static const bg = Color(0xFF090C0D);
  static const surface = Color(0xFF131819);
  static const surface2 = Color(0xFF1A2020);
  static const lime = Color(0xFFD6FF45);
  static const white = Color(0xFFF4F6F0);
  static const text = Color(0xFFDCE2D9);
  static const muted = Color(0xFF818B84);
  static const faint = Color(0xFF515B55);
  static const orange = Color(0xFFFF945C);
  static const blue = Color(0xFF71B9FF);
  static const border = Color(0xFF29312D);
}

TextStyle _display({
  double size = 20,
  FontWeight weight = FontWeight.w700,
  Color color = _P.white,
  double letterSpacing = -0.8,
}) =>
    GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: 1.1,
    );

TextStyle _body({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = _P.text,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: -0.2,
    );

TextStyle _mono({
  double size = 10,
  FontWeight weight = FontWeight.w600,
  Color color = _P.muted,
  double letterSpacing = 1.2,
}) =>
    GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );

class ProfileScreen extends StatefulWidget {
  final String initialName;
  final String initialEmoji;
  final String? initialImagePath;
  final int level;
  final int streak;
  final int totalWorkouts;
  final double totalVolume;

  const ProfileScreen({
    super.key,
    required this.initialName,
    required this.initialEmoji,
    this.initialImagePath,
    this.level = 1,
    this.streak = 0,
    this.totalWorkouts = 0,
    this.totalVolume = 0,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nameCtrl;

  late String _emoji;
  late String? _imagePath;

  String? _nameError;
  bool _saving = false;
  bool _emojiExpanded = false;

  static const List<String> _emojis = [
    '💪', '🏋️', '🏃', '🧘', '🚴', '🤸',
    '🥊', '🏊', '🔥', '⚡', '🦁', '🐺',
    '🦅', '👑', '🎯', '🌱', '🌿', '🍃',
    '⭐', '✨', '🎨', '🎸', '🧠', '💎',
  ];

  bool get _hasPhoto => _imagePath != null && _imagePath!.isNotEmpty;

  double get _r =>
      (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2);

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _emoji = widget.initialEmoji;
    _imagePath = widget.initialImagePath;

    _nameCtrl.addListener(() {
      if (_nameError != null) {
        setState(() => _nameError = null);
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 900,
        maxHeight: 900,
        preferredCameraDevice: CameraDevice.front,
      );

      if (picked == null || !mounted) return;

      // Кэш image_picker чистится ОС — копируем в documents.
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/profile_avatar');
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }
      final name = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final saved = await File(picked.path).copy('${folder.path}/$name');

      // Прежний наш файл аватара больше не нужен.
      final old = _imagePath;
      if (old != null && old.startsWith(folder.path) && old != saved.path) {
        try {
          await File(old).delete();
        } catch (_) {}
      }

      setState(() {
        _imagePath = saved.path;
        _emojiExpanded = false;
      });

      HapticFeedback.selectionClick();
    } catch (_) {
      if (!mounted) return;
      _snack(source == ImageSource.camera
          ? 'Не удалось открыть камеру'
          : 'Не удалось открыть галерею');
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();

    if (name.isEmpty) {
      setState(() => _nameError = 'Введи имя');
      HapticFeedback.lightImpact();
      return;
    }

    setState(() => _saving = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('profile_name', name);
      await prefs.setString('avatar_emoji', _emoji);

      if (_hasPhoto) {
        await prefs.setString('avatar_image_path', _imagePath!);
      } else {
        await prefs.remove('avatar_image_path');
      }

      if (!mounted) return;

      HapticFeedback.mediumImpact();

      Navigator.pop(
        context,
        ProfileResult(
          name: name,
          emoji: _emoji,
          imagePath: _hasPhoto ? _imagePath : null,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('Не удалось сохранить профиль');
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: _body(color: _P.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _P.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;

    return Scaffold(
      backgroundColor: _P.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _topBar(r),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  r * 22, r * 20, r * 22, r * 30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _profileHeader(r),
                    SizedBox(height: r * 32),
                    _sectionLabel('ЛИЧНАЯ ИНФОРМАЦИЯ'),
                    SizedBox(height: r * 12),
                    _nameField(r),
                    if (widget.totalWorkouts > 0) ...[
                      SizedBox(height: r * 32),
                      _sectionLabel('ТВОЯ АКТИВНОСТЬ'),
                      SizedBox(height: r * 14),
                      _stats(r),
                    ],
                    SizedBox(height: r * 32),
                    _sectionLabel('ФОТОГРАФИЯ'),
                    SizedBox(height: r * 12),
                    _photoActions(r),
                    SizedBox(height: r * 14),
                    _emojiSelector(r),
                    SizedBox(height: r * 34),
                    _saveButton(r),
                    SizedBox(height: r * 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // HEADER
  // ─────────────────────────────────────────────────────────────────────

  Widget _topBar(double r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r * 20, r * 10, r * 20, r * 8),
      child: Row(
        children: [
          _backButton(),
          const Spacer(),
          Text(
            'МОЙ ПРОФИЛЬ',
            style: _mono(size: 10, letterSpacing: 1.8),
          ),
          const Spacer(),
          const SizedBox(width: 42),
        ],
      ),
    );
  }

  Widget _backButton() {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _P.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _P.border),
        ),
        child: const Icon(
          Icons.arrow_back_rounded,
          size: 19,
          color: _P.text,
        ),
      ),
    );
  }

  Widget _profileHeader(double r) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: _showAvatarActions,
          child: Stack(
            children: [
              Container(
                width: r * 100,
                height: r * 100,
                decoration: BoxDecoration(
                  color: _P.surface2,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _P.lime.withOpacity(0.7),
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: _hasPhoto
                    ? Image.file(
                  File(_imagePath!),
                  fit: BoxFit.cover,
                  width: r * 100,
                  height: r * 100,
                  errorBuilder: (_, __, ___) => Text(
                    _emoji,
                    style: TextStyle(fontSize: r * 43),
                  ),
                )
                    : Text(
                  _emoji,
                  style: TextStyle(fontSize: r * 43),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 1,
                child: Container(
                  width: r * 30,
                  height: r * 30,
                  decoration: BoxDecoration(
                    color: _P.lime,
                    shape: BoxShape.circle,
                    border: Border.all(color: _P.bg, width: 3),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: r * 13,
                    color: _P.bg,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: r * 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ПРИВЕТ,',
                style: _mono(size: 9, color: _P.muted),
              ),
              SizedBox(height: r * 5),
              Text(
                _nameCtrl.text.trim().isEmpty
                    ? 'Твоё имя'
                    : _nameCtrl.text.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _display(size: 25),
              ),
              SizedBox(height: r * 9),
              Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    size: 15,
                    color: _P.lime,
                  ),
                  SizedBox(width: r * 5),
                  Text(
                    'LEVEL ${widget.level}',
                    style: _mono(
                      size: 10,
                      color: _P.lime,
                      weight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // SECTION LABEL
  // ─────────────────────────────────────────────────────────────────────

  Widget _sectionLabel(String label) {
    return Row(
      children: [
        Text(
          label,
          style: _mono(
            size: 9,
            weight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Container(height: 1, color: _P.border)),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // NAME
  // ─────────────────────────────────────────────────────────────────────

  Widget _nameField(double r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: r * 15),
          decoration: BoxDecoration(
            color: _P.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: _nameError != null ? _P.orange : _P.border,
            ),
          ),
          child: TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            style: _body(
              size: 16,
              weight: FontWeight.w600,
              color: _P.white,
            ),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Введи своё имя',
              hintStyle: _body(size: 15, color: _P.faint),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: r * 17),
              suffixIcon: Icon(
                Icons.edit_outlined,
                size: 17,
                color: _P.muted,
              ),
            ),
          ),
        ),
        if (_nameError != null) ...[
          SizedBox(height: r * 7),
          Text(
            _nameError!,
            style: _body(size: 11, color: _P.orange),
          ),
        ],
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // STATISTICS
  // ─────────────────────────────────────────────────────────────────────

  Widget _stats(double r) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r * 13,
        vertical: r * 17,
      ),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _P.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _stat(
              '${widget.streak}',
              'ДНЕЙ',
              Icons.local_fire_department_rounded,
              _P.orange,
            ),
          ),
          _statDivider(),
          Expanded(
            child: _stat(
              '${widget.totalWorkouts}',
              'ТРЕНИРОВОК',
              Icons.fitness_center_rounded,
              _P.lime,
            ),
          ),
          _statDivider(),
          Expanded(
            child: _stat(
              _shortKg(widget.totalVolume),
              'ТОННАЖ',
              Icons.monitor_weight_outlined,
              _P.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(
      String value,
      String label,
      IconData icon,
      Color color,
      ) {
    return Column(
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(height: 9),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: _display(size: 22),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: _mono(size: 8, letterSpacing: 0.3),
        ),
      ],
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 48,
      color: _P.border,
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // PHOTO ACTIONS
  // ─────────────────────────────────────────────────────────────────────

  Widget _photoActions(double r) {
    return Row(
      children: [
        Expanded(
          child: _photoAction(
            icon: Icons.camera_alt_outlined,
            title: 'Камера',
            color: _P.lime,
            onTap: () => _pickImage(ImageSource.camera),
          ),
        ),
        SizedBox(width: r * 10),
        Expanded(
          child: _photoAction(
            icon: Icons.photo_outlined,
            title: 'Галерея',
            color: _P.blue,
            onTap: () => _pickImage(ImageSource.gallery),
          ),
        ),
      ],
    );
  }

  Widget _photoAction({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _P.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 51,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _P.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: _body(size: 12, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // COLLAPSIBLE EMOJI PICKER
  // ─────────────────────────────────────────────────────────────────────

  Widget _emojiSelector(double r) {
    return Container(
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _P.border),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _emojiExpanded = !_emojiExpanded);
            },
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: r * 14,
                vertical: r * 13,
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _P.surface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _emoji,
                      style: const TextStyle(fontSize: 19),
                    ),
                  ),
                  SizedBox(width: r * 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Выбрать эмодзи',
                          style: _body(
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Или использовать символ вместо фото',
                          style: _body(
                            size: 10,
                            color: _P.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _emojiExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _P.muted,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: EdgeInsets.fromLTRB(
                r * 13, 0, r * 13, r * 14,
              ),
              child: Column(
                children: [
                  Container(height: 1, color: _P.border),
                  SizedBox(height: r * 13),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _emojis.length,
                    gridDelegate:
                    SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6,
                      crossAxisSpacing: r * 7,
                      mainAxisSpacing: r * 7,
                    ),
                    itemBuilder: (context, index) {
                      final emoji = _emojis[index];
                      final selected = !_hasPhoto && _emoji == emoji;

                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _emoji = emoji;
                            _imagePath = null;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            color: selected
                                ? _P.lime.withOpacity(0.12)
                                : _P.surface2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? _P.lime : _P.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            emoji,
                            style: TextStyle(fontSize: r * 22),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            crossFadeState: _emojiExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // SAVE
  // ─────────────────────────────────────────────────────────────────────

  Widget _saveButton(double r) {
    return SizedBox(
      width: double.infinity,
      height: r * 55,
      child: Material(
        color: _P.lime,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: _saving ? null : _save,
          borderRadius: BorderRadius.circular(15),
          child: Opacity(
            opacity: _saving ? 0.65 : 1,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_saving)
                  const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _P.bg,
                    ),
                  )
                else
                  const Icon(
                    Icons.check_rounded,
                    color: _P.bg,
                    size: 19,
                  ),
                const SizedBox(width: 9),
                Text(
                  _saving ? 'СОХРАНЕНИЕ...' : 'СОХРАНИТЬ ИЗМЕНЕНИЯ',
                  style: _mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: _P.bg,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // AVATAR ACTIONS
  // ─────────────────────────────────────────────────────────────────────

  void _showAvatarActions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
          decoration: const BoxDecoration(
            color: _P.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(25),
            ),
            border: Border(top: BorderSide(color: _P.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _P.faint,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'ИЗМЕНИТЬ ФОТО ПРОФИЛЯ',
                    style: _mono(
                      size: 10,
                      color: _P.lime,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                _sheetAction(
                  ctx,
                  Icons.camera_alt_outlined,
                  'Сделать фото',
                  _P.lime,
                      () => _pickImage(ImageSource.camera),
                ),
                const SizedBox(height: 9),
                _sheetAction(
                  ctx,
                  Icons.photo_outlined,
                  'Выбрать из галереи',
                  _P.blue,
                      () => _pickImage(ImageSource.gallery),
                ),
                const SizedBox(height: 9),
                _sheetAction(
                  ctx,
                  Icons.emoji_emotions_outlined,
                  'Использовать эмодзи',
                  _P.orange,
                      () {
                    setState(() {
                      _imagePath = null;
                      _emojiExpanded = true;
                    });
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetAction(
      BuildContext ctx,
      IconData icon,
      String title,
      Color color,
      VoidCallback onTap,
      ) {
    return Material(
      color: _P.surface2,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          Navigator.pop(ctx);
          onTap();
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: _body(
                    size: 13,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _P.faint,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortKg(double value) {
    if (value >= 1000) {
      final k = value / 1000;
      return k >= 10
          ? '${k.toStringAsFixed(0)}k'
          : '${k.toStringAsFixed(1)}k';
    }
    return value.round().toString();
  }
}
