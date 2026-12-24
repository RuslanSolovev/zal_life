import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../fitness/providers/fitness_provider.dart';
import '../../models/ladder_models.dart';
import '../../providers/ladder_provider.dart';
import '../../services/ladder_rules.dart';
import '../ladder_ui.dart';
import 'ladder_session_screen.dart';
import 'ladder_stats_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// ZAL LIFE — LADDER SETUP
// THE ASCENT / ISSUE 02
//
// Visual redesign only. Keeps the existing LadderProvider.start()
// contract, models, rules, statistics and navigation.
// ═══════════════════════════════════════════════════════════════════════

class LadderSetupScreen extends StatefulWidget {
  const LadderSetupScreen({super.key});

  @override
  State<LadderSetupScreen> createState() => _LadderSetupScreenState();
}

class _LadderSetupScreenState extends State<LadderSetupScreen> {
  static const Color _bg = Color(0xFF0A0C0E);
  static const Color _panel = Color(0xFF15191D);
  static const Color _panel2 = Color(0xFF1D2227);
  static const Color _ink = Color(0xFFF2F0EA);
  static const Color _muted = Color(0xFF92999B);
  static const Color _line = Color(0xFF30383D);
  static const Color _red = Color(0xFFFF594D);
  static const Color _redDim = Color(0xFF351D1B);
  static const Color _paper = Color(0xFFF1EFE8);
  static const Color _paperInk = Color(0xFF171A1C);

  static const _playerEmojis = [
    '💪', '🔥', '⚡', '🐺', '🦍', '🚀', '🥊', '🧗',
  ];

  static const _playerColors = [
    0xFF5C9975, 0xFFC98760, 0xFF7296C6,
    0xFFC49B42, 0xFFD77D82, 0xFF9B85C4,
  ];

  final _uuid = const Uuid();
  final _nameCtrl = TextEditingController();

  LadderExercise _exercise = LadderExercise.pullups;
  LadderMode _mode = LadderMode.solo;
  LadderDirection _direction = LadderDirection.up;
  LadderFailRule _failRule = LadderFailRule.stop;

  int _startRung = 1;
  int _topRung = 10;
  int _lives = 3;

  bool _judged = false;
  bool _starting = false;

  late List<LadderPlayer> _players;

  bool get _canStart =>
      !_starting && (_mode == LadderMode.solo || _players.length >= 2);

  @override
  void initState() {
    super.initState();
    _players = [
      const LadderPlayer(id: 'owner', name: 'Я', emoji: '💪', order: 0),
    ];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() {
      final i = _players.length;
      _players.add(
        LadderPlayer(
          id: _uuid.v4(),
          name: name,
          emoji: _playerEmojis[i % _playerEmojis.length],
          colorValue: _playerColors[i % _playerColors.length],
          order: i,
        ),
      );
      _nameCtrl.clear();
    });
    HapticFeedback.selectionClick();
  }

  void _removePlayer(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _players.removeWhere((player) => player.id == id);
      for (var i = 0; i < _players.length; i++) {
        _players[i] = _players[i].copyWith(order: i);
      }
    });
  }

  void _setMode(LadderMode mode) {
    setState(() {
      _mode = mode;
      _failRule = mode == LadderMode.solo
          ? LadderFailRule.stop
          : LadderFailRule.eliminate;
    });
    HapticFeedback.selectionClick();
  }

  Future<void> _start() async {
    if (!_canStart) return;
    HapticFeedback.mediumImpact();
    setState(() => _starting = true);

    try {
      final ladder = context.read<LadderProvider>();
      final fitness = context.read<FitnessProvider>();

      final session = await ladder.start(
        exercise: _exercise,
        mode: _mode,
        players: _players,
        direction: _direction,
        failRule: _failRule,
        startRung: _startRung,
        topRung: _topRung,
        lives: _lives,
        exerciseId: _exercise.defaultExerciseId,
        bodyWeight: fitness.profile?.currentWeight,
        judged: _judged,
      );

      if (!mounted) return;
      await ladderReplace(
        context,
        LadderSessionScreen(sessionId: session.id),
      );
    } catch (e) {
      if (!mounted) return;
      final details = e.toString();
      final message = details.length > 150
          ? '${details.substring(0, 150)}…'
          : details;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Не удалось начать тренировку.\n$message',
            style: const TextStyle(color: _ink, fontSize: 12, height: 1.4),
          ),
          backgroundColor: _redDim,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ladder = context.watch<LadderProvider>();
    final forecast = LadderRules.forecast(
      ex: _exercise,
      mode: _mode,
      direction: _direction,
      startRung: _startRung,
      topRung: _topRung,
      players: _mode == LadderMode.solo ? 1 : _players.length,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          bottom: true,
          child: Stack(
            children: [
              ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 5, 20, 122),
                children: [
                  _header(),
                  const SizedBox(height: 27),
                  _hero(),
                  if (ladder.hasActive) ...[
                    const SizedBox(height: 25),
                    _resumeBanner(ladder),
                  ],
                  const SizedBox(height: 36),
                  _sectionHeader('01', 'Выбери движение', 'УПРАЖНЕНИЕ'),
                  const SizedBox(height: 17),
                  _exerciseGrid(ladder),
                  const SizedBox(height: 37),
                  _sectionHeader('02', 'Формат испытания', 'РЕЖИМ'),
                  const SizedBox(height: 17),
                  _modeSelector(),
                  if (_mode == LadderMode.versus) ...[
                    const SizedBox(height: 34),
                    _sectionHeader(
                      '03', 'Стартовая линия', 'УЧАСТНИКИ',
                      trailing: '${_players.length.toString().padLeft(2, '0')}',
                    ),
                    const SizedBox(height: 17),
                    _playersBlock(),
                  ],
                  const SizedBox(height: 36),
                  _sectionHeader(
                    _mode == LadderMode.versus ? '04' : '03',
                    'Построй маршрут',
                    'НАПРАВЛЕНИЕ И ДИСТАНЦИЯ',
                  ),
                  const SizedBox(height: 17),
                  _directionSelector(),
                  const SizedBox(height: 16),
                  _rungControls(),
                  const SizedBox(height: 18),
                  _routeBlueprint(),
                  const SizedBox(height: 36),
                  _sectionHeader(
                    _mode == LadderMode.versus ? '05' : '04',
                    'Правила отказа',
                    'УСЛОВИЯ ИСПЫТАНИЯ',
                  ),
                  const SizedBox(height: 17),
                  _failRuleSelector(),
                  if (_mode == LadderMode.versus) ...[
                    const SizedBox(height: 14),
                    _judgeToggle(),
                  ],
                  const SizedBox(height: 34),
                  _forecast(forecast),
                  const SizedBox(height: 25),
                  _closing(),
                ],
              ),
              Positioned(
                right: 20,
                bottom: 13,
                child: _startAction(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── HEADER ──────────────────────────────────────────────────────────

  Widget _header() {
    return Row(
      children: [
        _IconControl(
          icon: Icons.arrow_back_rounded,
          onTap: () => Navigator.pop(context),
        ),
        const Spacer(),
        const Column(
          children: [
            Text(
              'ZAL / PERFORMANCE',
              style: TextStyle(
                color: _muted,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'LADDER PROTOCOL',
              style: TextStyle(
                color: _ink,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        const Spacer(),
        _IconControl(
          icon: Icons.insights_rounded,
          accent: true,
          onTap: () => ladderPush(context, const LadderStatsScreen()),
        ),
      ],
    );
  }

  // ── HERO ────────────────────────────────────────────────────────────

  Widget _hero() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: _red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              'TRAINING CONFIGURATION  /  01',
              style: TextStyle(
                color: _muted,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.55,
              ),
            ),
          ],
        ),
        const SizedBox(height: 21),
        const Text(
          'СОБЕРИ',
          style: TextStyle(
            color: _ink,
            fontSize: 43,
            height: .94,
            letterSpacing: -2.7,
            fontWeight: FontWeight.w900,
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Text(
                'СВОЙ ПРЕДЕЛ.',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: _red,
                  fontSize: 39,
                  height: 1.02,
                  letterSpacing: -2.4,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 5, left: 7),
              child: Text(
                'L / 02',
                style: TextStyle(
                  color: _muted.withValues(alpha: .8),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        const Text(
          'Настрой испытание под себя. Выбери движение, '
              'определи маршрут и выходи на старт.',
          style: TextStyle(color: _muted, fontSize: 12, height: 1.55),
        ),
        const SizedBox(height: 22),
        _HeroRouteMark(),
      ],
    );
  }

  Widget _resumeBanner(LadderProvider ladder) {
    final session = ladder.active!;
    return Material(
      color: _panel,
      child: InkWell(
        onTap: () => ladderPush(
          context,
          LadderSessionScreen(sessionId: session.id),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 47,
                color: _red,
              ),
              const SizedBox(width: 13),
              Text(session.exercise.emoji, style: const TextStyle(fontSize: 25)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SESSION IN PROGRESS',
                      style: TextStyle(
                        color: _red,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${session.exercise.title}  /  ступень ${session.currentRung}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Вернуться к незавершённому испытанию',
                      style: TextStyle(color: _muted, fontSize: 9),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: _red, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ── SECTION HEADER ──────────────────────────────────────────────────

  Widget _sectionHeader(
      String number,
      String title,
      String eyebrow, {
        String? trailing,
      }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          number,
          style: const TextStyle(
            color: _red,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: .7,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 22,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.8,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: const TextStyle(
              color: _red,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }

  // ── EXERCISES ────────────────────────────────────────────────────────

  Widget _exerciseGrid(LadderProvider ladder) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 350;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: LadderExercise.values.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 11,
            mainAxisExtent: compact ? 130 : 139,
          ),
          itemBuilder: (_, i) {
            final exercise = LadderExercise.values[i];
            final selected = exercise == _exercise;
            final stats = ladder.statsFor(exercise);
            final record = stats.isEmpty
                ? 'НОВЫЙ МАРШРУТ'
                : 'РЕКОРД  ${stats.bestRung}  /  ${stats.sessions} СЕСС.';
            return _ExerciseOption(
              exercise: exercise,
              selected: selected,
              record: record,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _exercise = exercise);
              },
            );
          },
        );
      },
    );
  }

  // ── MODE ────────────────────────────────────────────────────────────

  Widget _modeSelector() {
    return Row(
      children: LadderMode.values.map((mode) {
        final selected = mode == _mode;
        final solo = mode == LadderMode.solo;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: solo ? 10 : 0),
            child: _ModeOption(
              mode: mode,
              selected: selected,
              onTap: () => _setMode(mode),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── PLAYERS ─────────────────────────────────────────────────────────

  Widget _playersBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 15, 14, 14),
          decoration: const BoxDecoration(
            color: _panel,
            border: Border(top: BorderSide(color: _line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'ПОРЯДОК ВЫХОДА',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  Text(
                    '${_players.length} ${lPlural(_players.length, "ИГРОК", "ИГРОКА", "ИГРОКОВ")}',
                    style: const TextStyle(
                      color: _red,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              SizedBox(
                height: 74,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _players.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final player = _players[i];
                    final isOwner = player.isOwner;
                    final color = isOwner ? _red : player.color;
                    return SizedBox(
                      width: 54,
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _panel2,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: color,
                                    width: isOwner ? 2 : 1,
                                  ),
                                ),
                                child: Text(
                                  player.emoji,
                                  style: const TextStyle(fontSize: 21),
                                ),
                              ),
                              Positioned(
                                right: -3,
                                bottom: -3,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: _bg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                              if (!isOwner)
                                Positioned(
                                  right: -8,
                                  top: -7,
                                  child: GestureDetector(
                                    onTap: () => _removePlayer(player.id),
                                    child: Container(
                                      width: 19,
                                      height: 19,
                                      decoration: const BoxDecoration(
                                        color: _redDim,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        color: _red,
                                        size: 12,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isOwner ? 'ТЫ' : player.name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isOwner ? _red : _ink,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addPlayer(),
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      cursorColor: _red,
                      decoration: InputDecoration(
                        hintText: 'Имя нового участника',
                        hintStyle: const TextStyle(color: _muted, fontSize: 12),
                        filled: true,
                        fillColor: _bg,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 15,
                        ),
                        enabledBorder: const OutlineInputBorder(
                          borderSide: BorderSide(color: _line),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderSide: BorderSide(color: _red, width: 1.3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  _SquareAction(
                    icon: Icons.add_rounded,
                    onTap: _addPlayer,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        const Text(
          'Первый участник — ты. В дневник записываются только твои повторы.',
          style: TextStyle(color: _muted, fontSize: 9, height: 1.45),
        ),
      ],
    );
  }

  // ── ROUTE ───────────────────────────────────────────────────────────

  Widget _directionSelector() {
    return Row(
      children: LadderDirection.values.map((direction) {
        final selected = direction == _direction;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: direction == LadderDirection.values.last ? 0 : 7,
            ),
            child: _DirectionOption(
              direction: direction,
              selected: selected,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _direction = direction;
                  if (_topRung < _startRung) _topRung = _startRung;
                });
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _rungControls() {
    if (_direction == LadderDirection.up) {
      return Row(
        children: [
          Expanded(
            child: _RungStepper(
              label: 'СТАРТОВАЯ СТУПЕНЬ',
              value: _startRung,
              min: 1,
              max: 20,
              onChanged: (v) => setState(() {
                _startRung = v;
                if (_topRung < v) _topRung = v;
              }),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: _OpenRouteNote(),
          ),
        ],
      );
    }
    if (_direction == LadderDirection.down) {
      return _RungStepper(
        label: 'ВЕРХНЯЯ СТУПЕНЬ / СТАРТ',
        value: _topRung,
        min: _startRung,
        max: 50,
        onChanged: (v) => setState(() => _topRung = v),
        wide: true,
      );
    }
    return Row(
      children: [
        Expanded(
          child: _RungStepper(
            label: 'НИЖНЯЯ',
            value: _startRung,
            min: 1,
            max: 20,
            onChanged: (v) => setState(() {
              _startRung = v;
              if (_topRung < v) _topRung = v;
            }),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RungStepper(
            label: 'ВЕРШИНА',
            value: _topRung,
            min: _startRung,
            max: 50,
            onChanged: (v) => setState(() => _topRung = v),
          ),
        ),
      ],
    );
  }

  Widget _routeBlueprint() {
    final open = _direction == LadderDirection.up;
    final span = (_topRung - _startRung + 1).clamp(1, 50).toInt();
    final count = _direction == LadderDirection.pyramid
        ? span * 2 - 1
        : span;

    List<int> sequence;
    if (_direction == LadderDirection.up) {
      sequence = List.generate(5, (i) => _startRung + i);
    } else if (_direction == LadderDirection.down) {
      sequence = List.generate(span.clamp(1, 6), (i) => _topRung - i);
    } else if (span == 1) {
      sequence = [_startRung];
    } else if (span == 2) {
      sequence = [_startRung, _topRung, _startRung];
    } else {
      sequence = [
        _startRung,
        _startRung + 1,
        _topRung,
        _topRung - 1,
        _startRung,
      ];
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 16),
      decoration: BoxDecoration(
        color: _panel,
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'ROUTE BLUEPRINT',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              Text(
                open ? 'OPEN END' : '$count СТУПЕНЕЙ',
                style: const TextStyle(
                  color: _red,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            open
                ? 'Подъём без заданной вершины'
                : _direction == LadderDirection.down
                ? 'Спуск от $_topRung к $_startRung'
                : 'Подъём к $_topRung и обратный спуск',
            style: const TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            open
                ? 'Каждая ступень добавляет один повтор. Продолжай до отказа.'
                : 'Предпросмотр последовательности нагрузки.',
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 94,
            child: CustomPaint(
              painter: _RouteLinePainter(
                values: sequence,
                direction: _direction,
                start: _startRung,
                top: _topRung,
                open: open,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < sequence.length; i++) ...[
                    Expanded(
                      child: _RouteNode(
                        value: sequence[i],
                        index: i,
                        active: i == 0,
                        peak: _direction == LadderDirection.pyramid &&
                            sequence[i] == _topRung,
                        descending: _direction == LadderDirection.down ||
                            (_direction == LadderDirection.pyramid &&
                                i >= sequence.length - 2),
                      ),
                    ),
                  ],
                  if (open || count > sequence.length)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 17),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        color: _red,
                        size: 19,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              _RouteLegend(color: _red, label: 'СТАРТ'),
              const SizedBox(width: 16),
              _RouteLegend(color: const Color(0xFF7C8589), label: 'ПРОДОЛЖЕНИЕ'),
              if (_direction == LadderDirection.pyramid) ...[
                const SizedBox(width: 16),
                _RouteLegend(color: _ink, label: 'ВЕРШИНА'),
              ],
            ],
          ),
          if (open) ...[
            const SizedBox(height: 13),
            const Divider(color: _line, height: 1),
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(Icons.all_inclusive_rounded, color: _red, size: 15),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'ФИНИШ ОПРЕДЕЛЯЕТ ТВОЯ ФОРМА',
                    style: TextStyle(
                      color: _red,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── FAILURE RULES ───────────────────────────────────────────────────

  Widget _failRuleSelector() {
    final rules = LadderFailRule.values.where(
          (rule) => _mode == LadderMode.versus ||
          rule != LadderFailRule.eliminate,
    ).toList();

    return Column(
      children: [
        for (final rule in rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _FailRuleOption(
              rule: rule,
              selected: _failRule == rule,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _failRule = rule);
              },
            ),
          ),
        if (_failRule == LadderFailRule.lives) ...[
          const SizedBox(height: 8),
          _RungStepper(
            label: 'ЖИЗНЕЙ НА УЧАСТНИКА',
            value: _lives,
            min: 1,
            max: 9,
            wide: true,
            onChanged: (v) => setState(() => _lives = v),
          ),
        ],
      ],
    );
  }

  Widget _judgeToggle() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _judged = !_judged);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: _line),
            bottom: BorderSide(color: _line),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.gavel_rounded,
              color: _judged ? _red : _muted,
              size: 20,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Судья фиксирует повторы',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Отметить сессию как проверенную',
                    style: TextStyle(color: _muted, fontSize: 9),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 39,
              height: 23,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: _judged ? _red : _panel2,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _judged ? _red : _line),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 180),
                alignment: _judged
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── FORECAST ────────────────────────────────────────────────────────

  Widget _forecast(LadderForecast forecast) {
    final open = _direction == LadderDirection.up;
    final players = _mode == LadderMode.solo ? 1 : _players.length;

    return Container(
      color: _paper,
      padding: const EdgeInsets.fromLTRB(19, 19, 19, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'LOAD REPORT',
                  style: TextStyle(
                    color: Color(0xFF77766F),
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const Icon(
                Icons.query_stats_rounded,
                color: _red,
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            open ? 'СТАРТОВАЯ НАГРУЗКА' : 'ОБЩИЙ ОБЪЁМ',
            style: const TextStyle(
              color: Color(0xFF77766F),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                open ? '$_startRung' : '${forecast.repsPerPlayer}',
                style: const TextStyle(
                  color: _paperInk,
                  fontSize: 57,
                  height: .95,
                  letterSpacing: -3,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 9, bottom: 8),
                child: Text(
                  open ? 'ПОВТОРОВ В ПЕРВОМ ПОДХОДЕ' : 'ПОВТОРЕНИЙ / ЧЕЛОВЕК',
                  style: const TextStyle(
                    color: Color(0xFF77766F),
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .65,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: const Color(0xFFD7D4CC)),
          const SizedBox(height: 14),
          if (open)
            const Text(
              'Маршрут не имеет фиксированной вершины. Общий объём и длительность зависят от того, сколько ступеней ты пройдёшь.',
              style: TextStyle(
                color: Color(0xFF696861),
                fontSize: 10,
                height: 1.5,
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _ReportMetric(
                    value: '${forecast.rungs}',
                    label: 'СТУПЕНЕЙ',
                  ),
                ),
                if (_mode == LadderMode.versus)
                  Expanded(
                    child: _ReportMetric(
                      value: '${forecast.repsPerPlayer * players}',
                      label: 'ПОВТОРОВ НА ВСЕХ',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              _mode == LadderMode.solo
                  ? 'Теоретическая сумма при полном прохождении диапазона. Это план, а не прогноз твоего фактического результата.'
                  : 'Плановый объём при полном прохождении маршрута всеми участниками.',
              style: const TextStyle(
                color: Color(0xFF77766F),
                fontSize: 9,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _closing() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Z / L',
          style: TextStyle(
            color: _red,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Не соревнуйся с чужими пределами. Поднимай собственную планку.',
            style: TextStyle(color: _muted, fontSize: 9, height: 1.5),
          ),
        ),
      ],
    );
  }

  // ── START ACTION ────────────────────────────────────────────────────

  Widget _startAction() {
    final canShow = _canStart || _starting;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: canShow
          ? Material(
        key: const ValueKey('start'),
        color: _red,
        child: InkWell(
          onTap: _starting ? null : _start,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(17, 14, 15, 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_starting)
                  const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                const SizedBox(width: 7),
                Text(
                  _starting ? 'ГОТОВИМ' : 'НАЧАТЬ ИСПЫТАНИЕ',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .9,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              ],
            ),
          ),
        ),
      )
          : _mode == LadderMode.versus
          ? Container(
        key: const ValueKey('need-player'),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        color: _panel2,
        child: const Text(
          'ДОБАВЬ УЧАСТНИКА',
          style: TextStyle(
            color: _muted,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: .8,
          ),
        ),
      )
          : const SizedBox.shrink(key: ValueKey('empty')),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// COMPONENTS
// ═══════════════════════════════════════════════════════════════════════

class _IconControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool accent;

  const _IconControl({
    required this.icon,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF15191D),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            icon,
            size: 18,
            color: accent ? const Color(0xFFFF594D) : const Color(0xFFF2F0EA),
          ),
        ),
      ),
    );
  }
}

class _HeroRouteMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 67,
      child: CustomPaint(
        painter: _HeroMarkPainter(),
        child: const Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.only(bottom: 1),
            child: Text(
              'ONE MORE STEP. ONE MORE LIMIT.',
              style: TextStyle(
                color: Color(0xFF92999B),
                fontSize: 7,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final muted = Paint()
      ..color = const Color(0xFF30383D)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final active = Paint()
      ..color = const Color(0xFFFF594D)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    final base = size.height - 8;
    final stepW = size.width / 9;
    final stepH = 8.0;
    final path = Path()..moveTo(0, base);
    for (var i = 0; i < 8; i++) {
      path
        ..lineTo(stepW * (i + 1), base - stepH * i)
        ..lineTo(stepW * (i + 1), base - stepH * (i + 1));
    }
    path.lineTo(size.width, base - stepH * 8);
    canvas.drawLine(Offset(0, base + 3), Offset(size.width, base + 3), muted);
    canvas.drawPath(path, active);
    canvas.drawCircle(
      Offset(size.width, base - stepH * 8),
      3.5,
      Paint()..color = const Color(0xFFFF594D),
    );
  }

  @override
  bool shouldRepaint(covariant _HeroMarkPainter oldDelegate) => false;
}

class _ExerciseOption extends StatelessWidget {
  final LadderExercise exercise;
  final bool selected;
  final String record;
  final VoidCallback onTap;

  const _ExerciseOption({
    required this.exercise,
    required this.selected,
    required this.record,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFFF2F0EA);
    const muted = Color(0xFF92999B);
    const red = Color(0xFFFF594D);

    return Material(
      color: selected ? const Color(0xFF211816) : const Color(0xFF15191D),
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 190),
          padding: const EdgeInsets.fromLTRB(12, 12, 11, 10),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? red : const Color(0xFF30383D),
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 190),
                width: 53,
                height: 53,
                decoration: BoxDecoration(
                  color: selected ? red : const Color(0xFF22282D),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  exercise.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      exercise.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 11,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      record,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? red : muted,
                        fontSize: 6.5,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .25,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Padding(
                  padding: EdgeInsets.only(left: 3),
                  child: Icon(Icons.check_circle, color: red, size: 16),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  final LadderMode mode;
  final bool selected;
  final VoidCallback onTap;

  const _ModeOption({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final solo = mode == LadderMode.solo;
    const red = Color(0xFFFF594D);
    const ink = Color(0xFFF2F0EA);
    const muted = Color(0xFF92999B);

    return Material(
      color: selected ? const Color(0xFF251916) : const Color(0xFF15191D),
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.fromLTRB(14, 14, 13, 14),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? red : const Color(0xFF30383D),
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    solo ? Icons.person_outline_rounded : Icons.groups_2_outlined,
                    color: selected ? red : muted,
                    size: 21,
                  ),
                  const Spacer(),
                  if (selected)
                    const Icon(Icons.check_rounded, color: red, size: 16),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                mode.title.toUpperCase(),
                style: TextStyle(
                  color: selected ? red : ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                mode.hint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: muted,
                  fontSize: 9,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 2,
                width: selected ? 34 : 18,
                color: selected ? red : const Color(0xFF3A4247),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectionOption extends StatelessWidget {
  final LadderDirection direction;
  final bool selected;
  final VoidCallback onTap;

  const _DirectionOption({
    required this.direction,
    required this.selected,
    required this.onTap,
  });

  IconData get _icon {
    if (direction == LadderDirection.up) return Icons.north_east_rounded;
    if (direction == LadderDirection.down) return Icons.south_east_rounded;
    return Icons.change_history_rounded;
  }

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFFF594D);
    return Material(
      color: selected ? const Color(0xFF291A18) : const Color(0xFF15191D),
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? red : const Color(0xFF30383D),
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                _icon,
                color: selected ? red : const Color(0xFF92999B),
                size: 19,
              ),
              const SizedBox(height: 7),
              Text(
                direction.title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? red : const Color(0xFFF2F0EA),
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RungStepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool wide;

  const _RungStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
      decoration: const BoxDecoration(
        color: Color(0xFF15191D),
        border: Border(
          top: BorderSide(color: Color(0xFFFF594D), width: 2),
          bottom: BorderSide(color: Color(0xFF30383D)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF92999B),
              fontSize: 7,
              fontWeight: FontWeight.w900,
              letterSpacing: .8,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              _StepperButton(
                icon: Icons.remove_rounded,
                enabled: value > min,
                onTap: () => onChanged(value - 1),
              ),
              Expanded(
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 140),
                    child: Text(
                      '$value',
                      key: ValueKey(value),
                      style: const TextStyle(
                        color: Color(0xFFF2F0EA),
                        fontSize: 29,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.5,
                      ),
                    ),
                  ),
                ),
              ),
              _StepperButton(
                icon: Icons.add_rounded,
                enabled: value < max,
                filled: true,
                onTap: () => onChanged(value + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final bool filled;
  final VoidCallback onTap;

  const _StepperButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: !enabled
          ? const Color(0xFF20252A)
          : filled
          ? const Color(0xFFFF594D)
          : const Color(0xFF252B30),
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 16,
            color: !enabled
                ? const Color(0xFF51595D)
                : filled
                ? Colors.white
                : const Color(0xFFF2F0EA),
          ),
        ),
      ),
    );
  }
}

class _OpenRouteNote extends StatelessWidget {
  const _OpenRouteNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 82),
      padding: const EdgeInsets.fromLTRB(12, 12, 11, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF15191D),
        border: Border(
          top: BorderSide(color: Color(0xFF30383D)),
          bottom: BorderSide(color: Color(0xFF30383D)),
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'OPEN END',
            style: TextStyle(
              color: Color(0xFFFF594D),
              fontSize: 7,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Без заданной вершины. До технического отказа.',
            style: TextStyle(
              color: Color(0xFFF2F0EA),
              fontSize: 9,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteNode extends StatelessWidget {
  final int value;
  final int index;
  final bool active;
  final bool peak;
  final bool descending;

  const _RouteNode({
    required this.value,
    required this.index,
    required this.active,
    required this.peak,
    required this.descending,
  });

  @override
  Widget build(BuildContext context) {
    final color = active || peak
        ? const Color(0xFFFF594D)
        : const Color(0xFF7C8589);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (peak)
          const Padding(
            padding: EdgeInsets.only(bottom: 5),
            child: Icon(Icons.flag_rounded, color: Color(0xFFFF594D), size: 12),
          )
        else
          const SizedBox(height: 17),
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active || peak
                ? const Color(0xFF3B211E)
                : const Color(0xFF22282D),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: active || peak ? 1.5 : 1),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              color: active || peak
                  ? const Color(0xFFFF594D)
                  : const Color(0xFFF2F0EA),
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: 15,
          height: 2,
          color: active || peak
              ? const Color(0xFFFF594D)
              : const Color(0xFF41494E),
        ),
        const SizedBox(height: 4),
        Text(
          descending ? '↓' : '↑',
          style: TextStyle(
            color: active || peak
                ? const Color(0xFFFF594D)
                : const Color(0xFF7C8589),
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _RouteLinePainter extends CustomPainter {
  final List<int> values;
  final LadderDirection direction;
  final int start;
  final int top;
  final bool open;

  const _RouteLinePainter({
    required this.values,
    required this.direction,
    required this.start,
    required this.top,
    required this.open,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final path = Path();
    final dx = size.width / (values.length - 1);
    final range = (top - start).abs().clamp(1, 50);
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final normalized = (values[i] - start) / range;
      final y = direction == LadderDirection.down
          ? 29 + normalized * 32
          : 61 - normalized * 32;
      points.add(Offset(dx * i, y.clamp(24, 65).toDouble()));
    }
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    final base = Paint()
      ..color = const Color(0xFF3B4449)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final active = Paint()
      ..color = const Color(0xFFFF594D).withValues(alpha: .8)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, size.height - 2),
      Offset(size.width, size.height - 2),
      base,
    );
    canvas.drawPath(path, active);
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(
        points[i],
        2.2,
        Paint()
          ..color = i == 0
              ? const Color(0xFFFF594D)
              : const Color(0xFF899296),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RouteLinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.direction != direction ||
        oldDelegate.start != start ||
        oldDelegate.top != top ||
        oldDelegate.open != open;
  }
}

class _RouteLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _RouteLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 5, height: 5, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF92999B),
            fontSize: 6,
            fontWeight: FontWeight.w900,
            letterSpacing: .3,
          ),
        ),
      ],
    );
  }
}

class _FailRuleOption extends StatelessWidget {
  final LadderFailRule rule;
  final bool selected;
  final VoidCallback onTap;

  const _FailRuleOption({
    required this.rule,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF251A18) : const Color(0xFF15191D),
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected
                  ? const Color(0xFFFF594D)
                  : const Color(0xFF30383D),
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 21,
                height: 21,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFFF594D)
                        : const Color(0xFF586166),
                  ),
                  color: selected
                      ? const Color(0xFFFF594D)
                      : Colors.transparent,
                ),
                child: selected
                    ? const Icon(Icons.check, color: Colors.white, size: 13)
                    : null,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.title,
                      style: TextStyle(
                        color: selected
                            ? const Color(0xFFFF594D)
                            : const Color(0xFFF2F0EA),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rule.hint,
                      style: const TextStyle(
                        color: Color(0xFF92999B),
                        fontSize: 9,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Color(0xFFFF594D),
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  final String value;
  final String label;

  const _ReportMetric({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF171A1C),
            fontSize: 24,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF77766F),
            fontSize: 6.5,
            fontWeight: FontWeight.w900,
            letterSpacing: .45,
          ),
        ),
      ],
    );
  }
}

class _SquareAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _SquareAction({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFF594D),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: Colors.white, size: 23),
        ),
      ),
    );
  }
}
