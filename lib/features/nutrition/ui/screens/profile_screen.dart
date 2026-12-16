// features/profile/profile_screen.dart
// Профиль: полная панель управления + редактирование через onboarding-edit.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../day_feed/models/day_feed_models.dart';
import '../../../day_feed/models/work_profile.dart';
import '../../../onboarding/models/onboarding_draft.dart';
import '../../../onboarding/onboarding_controller.dart';
import '../../../onboarding/onboarding_flow.dart';
import '../../../onboarding/services/onboarding_commit.dart';
import '../../../onboarding/widgets/mini_river_preview.dart';
import '../../providers/nutrition_provider.dart';

// ═══════════════════════════════════════════════════════════
// RESULT
// ═══════════════════════════════════════════════════════════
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

// ═══════════════════════════════════════════════════════════
// PALETTE — LIGHT
// ═══════════════════════════════════════════════════════════
class _P {
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const faint = Color(0xFFC5CAC2);
  static const line = Color(0xFFEBEDE6);

  static const forest = Color(0xFF2A3B2E);
  static const lime = Color(0xFFD6E99E);
  static const sage = Color(0xFF7BA184);
  static const peach = Color(0xFFC89272);
  static const blue = Color(0xFF8CA6C9);
  static const rose = Color(0xFFD4878A);
  static const yellow = Color(0xFFC9A94E);
  static const violet = Color(0xFF9B8FCB);
}

// ═══════════════════════════════════════════════════════════
// TEXT HELPERS
// ═══════════════════════════════════════════════════════════
TextStyle _display({
  double size = 20,
  FontWeight weight = FontWeight.w800,
  Color color = _P.ink,
  double letterSpacing = -0.8,
  double height = 1.1,
}) =>
    GoogleFonts.manrope(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );

TextStyle _body({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = _P.ink,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: -0.2,
      height: 1.4,
    );

TextStyle _mono({
  double size = 10,
  FontWeight weight = FontWeight.w800,
  Color color = _P.muted,
  double letterSpacing = 1.4,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );

// ═══════════════════════════════════════════════════════════
// HELPERS
// ═══════════════════════════════════════════════════════════
Color _bmiColor(double v) {
  if (v <= 0) return _P.muted;
  if (v < 18.5) return _P.blue;
  if (v < 25) return _P.sage;
  if (v < 30) return _P.yellow;
  return _P.rose;
}

Color _metColor(double met) {
  if (met < 2.5) return _P.sage;
  if (met < 4.0) return _P.yellow;
  if (met < 6.0) return _P.peach;
  return _P.rose;
}

String _genderLabel(OnboardingGender? g) {
  switch (g) {
    case OnboardingGender.male:
      return 'Мужской';
    case OnboardingGender.female:
      return 'Женский';
    case null:
      return '—';
  }
}

String _formatWeekdays(List<int> days) {
  const labels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
  const workdays = {1, 2, 3, 4, 5};
  if (days.length == 5 && days.every(workdays.contains)) {
    return 'ПН–ПТ';
  }
  if (days.length == 7) return 'каждый день';
  if (days.isEmpty) return 'не выбрано';
  final sorted = [...days]..sort();
  return sorted.map((d) => labels[d - 1]).join(' ');
}

// ═══════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════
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
  String? _originalImagePath;
  bool _pickingImage = false;

  bool _saving = false;
  bool _loading = true;

  OnboardingDraft? _draft;
  double? _protein, _fat, _carbs;

  static const _emojis = [
    '💪', '🏋️', '🏃', '🧘', '🚴', '🤸',
    '🥊', '🏊', '🔥', '⚡', '🦁', '🐺',
    '🦅', '👑', '🎯', '🌱', '🌿', '🍃',
    '⭐', '✨', '🎨', '🎸', '🧠', '💎',
  ];

  bool get _hasPhoto => _imagePath != null && _imagePath!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _emoji = widget.initialEmoji;
    _imagePath = widget.initialImagePath;
    _originalImagePath = widget.initialImagePath;
    _nameCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDraft();
      _restoreLostImage();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    try {
      final draft = await OnboardingCommit.draftFromCurrent(context);
      if (!mounted) return;
      setState(() {
        _draft = draft;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }

    try {
      final n = context.read<NutritionProvider>();
      final p = n.userProfile;
      if (p != null && mounted) {
        setState(() {
          _protein = p.recommendedProtein;
          _fat = p.recommendedFat;
          _carbs = p.recommendedCarbs;
        });
      }
    } catch (_) {}
  }

  Future<void> _reloadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString('profile_name') ?? '';
      final emoji = prefs.getString('avatar_emoji') ?? '💪';
      final image = prefs.getString('avatar_image_path');
      if (mounted) {
        _nameCtrl.text = name;
        setState(() {
          _emoji = emoji;
          _imagePath = image;
          _originalImagePath = image;
        });
      }
    } catch (_) {}
    await _loadDraft();
  }

  Future<void> _editStep(String stepId) async {
    HapticFeedback.selectionClick();
    try {
      final draft = await OnboardingCommit.draftFromCurrent(context);
      draft.name = _nameCtrl.text.trim();
      draft.emoji = _emoji;
      draft.avatarPath = _imagePath;

      final index = kOnboardingSteps.indexWhere((s) => s.id == stepId);
      draft.stepIndex = index < 0 ? 0 : index;

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OnboardingFlow(initialDraft: draft),
        ),
      );
      if (mounted) await _reloadAll();
    } catch (_) {
      _snack('Не удалось открыть редактор');
    }
  }

  // ImagePicker на Android может потерять Activity во время открытия галереи.
  // Поэтому отдельно восстанавливаем результат через retrieveLostData().
  Future<void> _restoreLostImage() async {
    try {
      final response = await ImagePicker().retrieveLostData();
      if (response.isEmpty || !mounted) return;
      final files = response.files;
      if (files == null || files.isEmpty) return;
      await _storePickedImage(files.first);
    } catch (_) {
      // Восстановление — дополнительная страховка, не блокируем профиль.
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_pickingImage || _saving) return;
    _pickingImage = true;
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 1200,
        maxHeight: 1200,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null || !mounted) return;
      await _storePickedImage(picked);
    } catch (_) {
      _snack(source == ImageSource.camera
          ? 'Не удалось получить фото с камеры'
          : 'Не удалось выбрать фото');
    } finally {
      _pickingImage = false;
    }
  }

  Future<void> _storePickedImage(XFile picked) async {
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) throw Exception('Изображение пустое');

    // Проверяем, что файл действительно декодируется до того, как
    // показывать его в профиле или сохранять путь в настройках.
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final width = frame.image.width;
    final height = frame.image.height;
    frame.image.dispose();
    codec.dispose();
    if (width <= 0 || height <= 0) throw Exception('Некорректное изображение');

    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/profile_avatar');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }

    // Уникальное имя исключает перезапись/кэширование старого аватара.
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final finalFile = File('${folder.path}/avatar_$stamp.jpg');
    final tempFile = File('${folder.path}/.avatar_$stamp.tmp');
    await tempFile.writeAsBytes(bytes, flush: true);
    if (!await tempFile.exists() || await tempFile.length() != bytes.length) {
      throw Exception('Не удалось записать фото');
    }
    final saved = await tempFile.rename(finalFile.path);
    if (!await saved.exists() || await saved.length() == 0) {
      throw Exception('Фото не сохранено');
    }

    if (!mounted) return;
    setState(() => _imagePath = saved.path);
    HapticFeedback.selectionClick();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      HapticFeedback.lightImpact();
      _snack('Введи имя');
      return;
    }

    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      String? committedImagePath;
      if (_hasPhoto) {
        final candidate = File(_imagePath!);
        if (await candidate.exists() && await candidate.length() > 0) {
          committedImagePath = candidate.path;
        } else {
          throw Exception('Файл аватара не найден');
        }
      }

      await prefs.setString('profile_name', name);
      await prefs.setString('avatar_emoji', _emoji);
      if (committedImagePath != null) {
        await prefs.setString('avatar_image_path', committedImagePath);
      } else {
        await prefs.remove('avatar_image_path');
      }

      // Старый аватар удаляем только после успешной записи нового пути.
      // Если пользователь закрыл экран без сохранения, старый файл остаётся цел.
      final old = _originalImagePath;
      if (old != null && old.isNotEmpty && old != committedImagePath) {
        try {
          final oldFile = File(old);
          final dir = await getApplicationDocumentsDirectory();
          final ownedFolder = '${dir.path}/profile_avatar/';
          if (old.startsWith(ownedFolder) && await oldFile.exists()) {
            await oldFile.delete();
          }
        } catch (_) {}
      }
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.pop(
        context,
        ProfileResult(
          name: name,
          emoji: _emoji,
          imagePath: committedImagePath,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('Не удалось сохранить');
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        m,
        style: GoogleFonts.inter(
          color: _P.canvas,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: _P.ink,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ));
  }

  // ═════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _P.canvas,
      body: _loading
          ? const _LoadingScreen()
          : CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _hero()),
          SliverToBoxAdapter(child: _nameEdit()),
          if (_draft != null) ...[
            SliverToBoxAdapter(child: _bodySection(_draft!)),
            SliverToBoxAdapter(child: _goalSection(_draft!)),
            SliverToBoxAdapter(child: _workSection(_draft!)),
            SliverToBoxAdapter(child: _rhythmSection(_draft!)),
            SliverToBoxAdapter(child: _notifSection(_draft!)),
          ],
          SliverToBoxAdapter(child: _editAllCTA()),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  // HERO — full-bleed forest dark
  // ═════════════════════════════════════════════════════════
  Widget _hero() {
    return Container(
      color: _P.forest,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _heroBackButton(),
                  const Spacer(),
                  Text(
                    'МОЙ ПРОФИЛЬ',
                    style: _mono(
                      size: 10,
                      color: _P.lime.withOpacity(.75),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 42),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: _showAvatarSheet,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            color: _P.canvas.withOpacity(.06),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _P.lime.withOpacity(.5),
                              width: 1.5,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          alignment: Alignment.center,
                          child: _hasPhoto
                              ? Image.file(
                            File(_imagePath!),
                            fit: BoxFit.cover,
                            width: 110,
                            height: 110,
                            errorBuilder: (_, __, ___) => Text(
                              _emoji,
                              style: const TextStyle(fontSize: 46),
                            ),
                          )
                              : Text(
                            _emoji,
                            style: const TextStyle(fontSize: 46),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _P.lime,
                              shape: BoxShape.circle,
                              border: Border.all(color: _P.forest, width: 3),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 14,
                              color: _P.forest,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ПРИВЕТ,',
                          style: _mono(
                            size: 9.5,
                            color: _P.lime.withOpacity(.6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _nameCtrl.text.trim().isEmpty
                              ? 'Твоё имя'
                              : _nameCtrl.text.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _display(
                            size: 30,
                            color: _P.canvas,
                            letterSpacing: -1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _heroChip(
                              Icons.bolt_rounded,
                              'LVL ${widget.level}',
                              _P.lime,
                            ),
                            if (widget.streak > 0)
                              _heroChip(
                                Icons.local_fire_department_rounded,
                                '${widget.streak} ДН',
                                _P.peach,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroBackButton() {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _P.canvas.withOpacity(.08),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.arrow_back_rounded,
          size: 19,
          color: _P.canvas,
        ),
      ),
    );
  }

  Widget _heroChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: _mono(size: 9, color: color, letterSpacing: 0.6),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  // NAME EDIT
  // ═════════════════════════════════════════════════════════
  Widget _nameEdit() {
    return Container(
      color: _P.canvas,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('КАК ТЕБЯ ЗВАТЬ', style: _mono(size: 9.5)),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            style: _display(size: 24, letterSpacing: -0.8),
            cursorColor: _P.forest,
            cursorWidth: 2,
            decoration: InputDecoration(
              hintText: 'Твоё имя',
              hintStyle: _display(
                size: 24,
                color: _P.muted.withOpacity(.35),
                letterSpacing: -0.8,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isCollapsed: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 12),
          Container(height: 1.5, color: _P.ink),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _saving ? null : _save,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                color: _saving ? _P.line : _P.forest,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: _saving
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _P.lime,
                ),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_rounded,
                      color: _P.lime, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'СОХРАНИТЬ',
                    style: _mono(
                      size: 11,
                      color: _P.lime,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  // SECTION 01 — BODY
  // ═════════════════════════════════════════════════════════
  Widget _bodySection(OnboardingDraft d) {
    return _Section(
      number: '01',
      title: 'ТЕЛО',
      background: _P.canvas,
      textColor: _P.ink,
      accent: _P.sage,
      onEdit: () => _editStep('body'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _bigData('ПОЛ', _genderLabel(d.gender)),
              ),
              Expanded(
                child: _bigData(
                  'ВОЗРАСТ',
                  d.age == null ? '—' : '${d.age}',
                  unit: 'лет',
                ),
              ),
              Expanded(
                child: _bigData(
                  'РОСТ',
                  '${d.heightCm.round()}',
                  unit: 'см',
                ),
              ),
              Expanded(
                child: _bigData(
                  'ВЕС',
                  d.weightKg.toStringAsFixed(1),
                  unit: 'кг',
                ),
              ),
            ],
          ),
          const SizedBox(height: 34),
          _bmiBlock(d),
          const SizedBox(height: 34),
          Text('БАЗОВЫЙ ОБМЕН', style: _mono(size: 9.5)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '≈${d.bmr}',
                style: _display(size: 44, letterSpacing: -2),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'ккал',
                  style: _body(size: 13, color: _P.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bigData(String label, String value, {String? unit}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _mono(size: 9)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: _display(size: 26, letterSpacing: -1),
                ),
              ),
            ),
            if (unit != null) ...[
              const SizedBox(width: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  unit,
                  style: _body(size: 10.5, color: _P.muted),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _bmiBlock(OnboardingDraft d) {
    final bmi = d.bmi;
    final color = _bmiColor(bmi);
    final t = ((bmi - 15) / 20).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ИНДЕКС МАССЫ ТЕЛА', style: _mono(size: 9.5)),
                const SizedBox(height: 8),
                Text(
                  bmi <= 0 ? '—' : bmi.toStringAsFixed(1),
                  style: _display(
                    size: 44,
                    color: color,
                    letterSpacing: -2,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  d.bmiZone,
                  style: _body(
                    size: 13,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (ctx, cons) {
          final W = cons.maxWidth;
          return SizedBox(
            height: 24,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 8,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 35,
                            child: Container(color: _P.blue),
                          ),
                          Expanded(
                            flex: 65,
                            child: Container(color: _P.sage),
                          ),
                          Expanded(
                            flex: 50,
                            child: Container(color: _P.yellow),
                          ),
                          Expanded(
                            flex: 50,
                            child: Container(color: _P.rose),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  left: (W - 16) * t,
                  top: 0,
                  child: Container(
                    width: 16,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _P.canvas, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(.5),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('15', style: _mono(size: 8.5)),
            const Spacer(),
            Text('25', style: _mono(size: 8.5)),
            const Spacer(),
            Text('35', style: _mono(size: 8.5)),
          ],
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  // SECTION 02 — GOAL (sage tint)
  // ═════════════════════════════════════════════════════════
  Widget _goalSection(OnboardingDraft d) {
    return _Section(
      number: '02',
      title: 'ЦЕЛЬ',
      background: _P.sage.withOpacity(.10),
      textColor: _P.ink,
      accent: _P.peach,
      onEdit: () => _editStep('goal'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(d.goal.emoji, style: const TextStyle(fontSize: 44)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.goal.title,
                      style: _display(size: 30, letterSpacing: -1.2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${d.workoutsPerWeek} трен/нед',
                      style: _body(size: 13, color: _P.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 34),
          Text('НОРМА КАЛОРИЙ', style: _mono(size: 9.5)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${d.kcalGoal}',
                style: _display(
                  size: 72,
                  letterSpacing: -3,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  'ккал\nв день',
                  style: _body(
                    size: 12,
                    color: _P.muted,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (_protein != null && _fat != null && _carbs != null) ...[
            const SizedBox(height: 28),
            _macroStrips(),
          ],
        ],
      ),
    );
  }

  Widget _macroStrips() {
    final p = _protein ?? 0;
    final f = _fat ?? 0;
    final c = _carbs ?? 0;
    final total = p * 4 + f * 9 + c * 4;
    if (total <= 0) return const SizedBox.shrink();

    return SizedBox(
      height: 64,
      child: Row(
        children: [
          Expanded(
            flex: math.max(1, ((p * 4 / total) * 100).round()),
            child: _macroBlock('Б', '${p.round()}г', _P.blue),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: math.max(1, ((f * 9 / total) * 100).round()),
            child: _macroBlock('Ж', '${f.round()}г', _P.peach),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: math.max(1, ((c * 4 / total) * 100).round()),
            child: _macroBlock('У', '${c.round()}г', _P.lime),
          ),
        ],
      ),
    );
  }

  Widget _macroBlock(String letter, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(letter, style: _mono(size: 9.5, color: _P.ink)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: _display(size: 18, letterSpacing: -0.6),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  // SECTION 03 — WORK
  // ═════════════════════════════════════════════════════════
  Widget _workSection(OnboardingDraft d) {
    final met = d.workMet;
    final metColor = _metColor(met);
    final preset =
        kWorkPresets.where((p) => p.id == d.workPresetId).firstOrNull;

    return _Section(
      number: '03',
      title: 'РАБОТА',
      background: _P.canvas,
      textColor: _P.ink,
      accent: _P.blue,
      onEdit: () => _editStep('workProfile'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(preset?.emoji ?? '💼',
                  style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset?.name ?? 'Работа',
                      style: _display(size: 22, letterSpacing: -0.8),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatDayMinutes(d.workStartMin)} – ${formatDayMinutes(d.workEndMin)}',
                      style: _body(size: 13, color: _P.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('НАГРУЗКА', style: _mono(size: 9.5)),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        met.toStringAsFixed(1),
                        style: _display(
                          size: 36,
                          color: metColor,
                          letterSpacing: -1.4,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'MET',
                          style: _mono(size: 10, color: metColor),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  _metLabel(met),
                  style: _body(
                    size: 13,
                    color: metColor,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _metGauge(met),
        ],
      ),
    );
  }

  String _metLabel(double met) {
    if (met < 1.5) return 'покой';
    if (met < 2.5) return 'лёгкая';
    if (met < 4.0) return 'умеренная';
    if (met < 6.0) return 'активная';
    return 'тяжёлая';
  }

  Widget _metGauge(double met) {
    final t = ((met - 1.0) / 8.0).clamp(0.0, 1.0);
    final color = _metColor(met);
    return LayoutBuilder(builder: (ctx, cons) {
      final W = cons.maxWidth;
      return SizedBox(
        height: 24,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 8,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      Expanded(flex: 15, child: Container(color: _P.sage)),
                      Expanded(flex: 20, child: Container(color: _P.yellow)),
                      Expanded(flex: 25, child: Container(color: _P.peach)),
                      Expanded(flex: 40, child: Container(color: _P.rose)),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              left: (W - 16) * t,
              top: 0,
              child: Container(
                width: 16,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _P.canvas, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(.5),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // ═════════════════════════════════════════════════════════
  // SECTION 04 — RHYTHM (forest dark)
  // ═════════════════════════════════════════════════════════
  Widget _rhythmSection(OnboardingDraft d) {
    return _Section(
      number: '04',
      title: 'РИТМ ДНЯ',
      background: _P.forest,
      textColor: _P.canvas,
      accent: _P.lime,
      onEdit: () => _editStep('sleep'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DarkDayRibbon(draft: d),
          const SizedBox(height: 26),
          Row(
            children: [
              Expanded(
                child: _darkStat(
                  '🌅 Подъём',
                  formatDayMinutes(d.wakeMin),
                  _P.yellow,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _darkStat(
                  '😴 Отбой',
                  formatDayMinutes(d.sleepMin),
                  _P.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _darkStat(
                  '🎯 Сон',
                  '${(d.sleepGoalMin / 60).toStringAsFixed(1)} ч',
                  _P.violet,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _darkStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: color.withOpacity(.7), blurRadius: 8),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: _body(size: 11, color: _P.canvas.withOpacity(.55)),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: _display(size: 18, color: _P.canvas),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  // SECTION 05 — NOTIFICATIONS
  // ═════════════════════════════════════════════════════════
  Widget _notifSection(OnboardingDraft d) {
    return _Section(
      number: '05',
      title: 'НАПОМИНАНИЯ',
      background: _P.canvas,
      textColor: _P.ink,
      accent: _P.yellow,
      onEdit: () => _editStep('notifications'),
      child: Column(
        children: [
          _notifRow(
            icon: Icons.wb_sunny_rounded,
            title: 'Будильник',
            subtitle: d.alarmEnabled
                ? '${formatDayMinutes(d.wakeMin)} · ${_formatWeekdays(d.alarmWeekdays)}'
                : 'выключен',
            enabled: d.alarmEnabled,
            color: _P.yellow,
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: _P.line),
          const SizedBox(height: 16),
          _notifRow(
            icon: Icons.nights_stay_rounded,
            title: 'Умный отбой',
            subtitle: d.bedtimeReminderEnabled
                ? 'за 30 мин до сна'
                : 'выключен',
            enabled: d.bedtimeReminderEnabled,
            color: _P.violet,
          ),
        ],
      ),
    );
  }

  Widget _notifRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool enabled,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? color.withOpacity(.15) : _P.line,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            size: 20,
            color: enabled ? color : _P.muted,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: _display(size: 16, letterSpacing: -0.5),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: _body(size: 12, color: _P.muted),
              ),
            ],
          ),
        ),
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: enabled ? color : _P.line,
            shape: BoxShape.circle,
            boxShadow: enabled
                ? [
              BoxShadow(
                color: color.withOpacity(.7),
                blurRadius: 10,
              ),
            ]
                : null,
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  // EDIT ALL CTA
  // ═════════════════════════════════════════════════════════
  Widget _editAllCTA() {
    return Container(
      color: _P.forest,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: GestureDetector(
        onTap: () => _editStep('name'),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: _P.lime,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.tune_rounded, color: _P.forest, size: 18),
              const SizedBox(width: 10),
              Text(
                'РЕДАКТИРОВАТЬ ПРОФИЛЬ',
                style: _mono(
                  size: 11,
                  color: _P.forest,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  // AVATAR / EMOJI SHEETS
  // ═════════════════════════════════════════════════════════
  void _showAvatarSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
        decoration: const BoxDecoration(
          color: _P.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                  color: _P.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('ФОТО ПРОФИЛЯ', style: _mono(size: 10)),
              ),
              const SizedBox(height: 14),
              _sheetAction(ctx, Icons.camera_alt_outlined, 'Сделать фото',
                  _P.forest, () => _pickImage(ImageSource.camera)),
              const SizedBox(height: 8),
              _sheetAction(ctx, Icons.photo_outlined,
                  'Выбрать из галереи', _P.blue,
                      () => _pickImage(ImageSource.gallery)),
              const SizedBox(height: 8),
              _sheetAction(ctx, Icons.emoji_emotions_outlined,
                  'Выбрать символ', _P.peach, _showEmojiSheet),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmojiSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
          decoration: const BoxDecoration(
            color: _P.paper,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: _P.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('ВЫБЕРИ СИМВОЛ', style: _mono(size: 10)),
                ),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _emojis.length,
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (_, i) {
                    final e = _emojis[i];
                    final sel = !_hasPhoto && _emoji == e;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setSheetState(() => _emoji = e);
                        setState(() {
                          _emoji = e;
                          _imagePath = null;
                        });
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: sel
                              ? _P.lime.withOpacity(.35)
                              : _P.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sel ? _P.lime : _P.line,
                            width: sel ? 1.5 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          e,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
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
      color: _P.canvas,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          Navigator.pop(ctx);
          onTap();
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: _body(size: 13, weight: FontWeight.w600),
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
}

// ═══════════════════════════════════════════════════════════
// LOADING
// ═══════════════════════════════════════════════════════════
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _P.forest,
      alignment: Alignment.center,
      child: const CircularProgressIndicator(color: _P.lime),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// SECTION WRAPPER — full-bleed + watermark number
// ═══════════════════════════════════════════════════════════
class _Section extends StatelessWidget {
  final String number;
  final String title;
  final Color background;
  final Color textColor;
  final Color accent;
  final VoidCallback onEdit;
  final Widget child;

  const _Section({
    required this.number,
    required this.title,
    required this.background,
    required this.textColor,
    required this.accent,
    required this.onEdit,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: background,
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          Positioned(
            right: 16,
            top: -20,
            child: Text(
              number,
              style: _display(
                size: 118,
                color: textColor.withOpacity(.05),
                letterSpacing: -6,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: _mono(
                        size: 9.5,
                        color: textColor.withOpacity(.55),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 1,
                        color: textColor.withOpacity(.1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: onEdit,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_outlined,
                                size: 12, color: accent),
                            const SizedBox(width: 5),
                            Text(
                              'ИЗМЕНИТЬ',
                              style: _mono(
                                size: 8.5,
                                color: accent,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// DARK DAY RIBBON (для forest-секции)
// ═══════════════════════════════════════════════════════════
class _DarkDayRibbon extends StatelessWidget {
  final OnboardingDraft draft;
  const _DarkDayRibbon({required this.draft});

  Color _color(PreviewKind k) {
    switch (k) {
      case PreviewKind.wake:
        return _P.yellow;
      case PreviewKind.commute:
        return _P.blue;
      case PreviewKind.work:
        return _P.sage;
      case PreviewKind.meal:
        return _P.peach;
      case PreviewKind.workout:
        return _P.lime;
      case PreviewKind.sleep:
        return _P.violet;
    }
  }

  @override
  Widget build(BuildContext context) {
    final segs = buildDayPreview(draft);
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: LayoutBuilder(builder: (ctx, cons) {
            final W = cons.maxWidth;
            return Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _P.canvas.withOpacity(.06),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                for (final s in segs) ..._spans(s, W),
              ],
            );
          }),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text('00',
                style: _mono(
                    size: 8.5, color: _P.canvas.withOpacity(.3))),
            const Spacer(),
            Text('06',
                style: _mono(
                    size: 8.5, color: _P.canvas.withOpacity(.3))),
            const Spacer(),
            Text('12',
                style: _mono(
                    size: 8.5, color: _P.canvas.withOpacity(.3))),
            const Spacer(),
            Text('18',
                style: _mono(
                    size: 8.5, color: _P.canvas.withOpacity(.3))),
            const Spacer(),
            Text('24',
                style: _mono(
                    size: 8.5, color: _P.canvas.withOpacity(.3))),
          ],
        ),
      ],
    );
  }

  List<Widget> _spans(PreviewSegment s, double W) {
    final pieces = <(double, double)>[];
    final startF = (s.start / 1440).clamp(0.0, 1.0);
    final endF = (s.end / 1440).clamp(0.0, 2.0);
    if (endF <= 1.0) {
      pieces.add((startF, endF));
    } else {
      pieces.add((startF, 1.0));
      pieces.add((0.0, (endF - 1.0).clamp(0.0, 1.0)));
    }
    final color = _color(s.kind);
    return pieces.map((p) {
      final (a, b) = p;
      final w = ((b - a) * W).clamp(2.0, W);
      return Positioned(
        left: a * W,
        top: 6,
        bottom: 6,
        width: w,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: color.withOpacity(.32),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: color.withOpacity(.7),
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: w >= 24
              ? Text(s.emoji, style: const TextStyle(fontSize: 12))
              : null,
        ),
      );
    }).toList();
  }
}