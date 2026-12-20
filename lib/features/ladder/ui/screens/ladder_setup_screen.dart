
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

class LadderSetupScreen extends StatefulWidget {
  const LadderSetupScreen({super.key});

  @override
  State<LadderSetupScreen> createState() => _LadderSetupScreenState();
}

class _LadderSetupScreenState extends State<LadderSetupScreen> {
  static const _playerEmojis = [
    '💪', '🔥', '⚡', '🐺', '🦍', '🚀', '🥊', '🧗',
  ];

  static const _playerColors = [
    0xFF5C9975,
    0xFFC98760,
    0xFF7296C6,
    0xFFC49B42,
    0xFFD77D82,
    0xFF9B85C4,
  ];

  static const Color _bg = Color(0xFF090C0B);
  static const Color _surface = Color(0xFF141A17);
  static const Color _surface2 = Color(0xFF1B241F);
  static const Color _ink = Color(0xFFF2F5EF);
  static const Color _muted = Color(0xFF87938A);
  static const Color _line = Color(0xFF29332D);
  static const Color _lime = Color(0xFFD4FF83);
  static const Color _sage = Color(0xFF8DAA91);
  static const Color _coral = Color(0xFFE58C72);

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

  @override
  void initState() {
    super.initState();

    _players = [
      const LadderPlayer(
        id: 'owner',
        name: 'Я',
        emoji: '💪',
        order: 0,
      ),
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
      _players.removeWhere((x) => x.id == id);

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

  bool get _canStart =>
      !_starting && (_mode == LadderMode.solo || _players.length >= 2);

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
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          backgroundColor: const Color(0xFF35231F),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _starting = false);
      }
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
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                  children: [
                    _intro(),

                    if (ladder.hasActive) ...[
                      const SizedBox(height: 22),
                      _resumeBanner(ladder),
                    ],

                    const SizedBox(height: 32),

                    _sectionHeading(
                      number: '01',
                      title: 'Упражнение',
                      subtitle: 'Выбери движение',
                    ),
                    const SizedBox(height: 15),
                    _exerciseGrid(ladder),

                    const SizedBox(height: 30),

                    _sectionHeading(
                      number: '02',
                      title: 'Формат',
                      subtitle: 'Как будет проходить тренировка',
                    ),
                    const SizedBox(height: 15),
                    _modeRow(),

                    if (_mode == LadderMode.versus) ...[
                      const SizedBox(height: 28),
                      _sectionHeading(
                        number: '03',
                        title: 'Участники',
                        subtitle: 'Кто выходит на старт',
                        trailing: '${_players.length}',
                      ),
                      const SizedBox(height: 15),
                      _playersBlock(),
                    ],

                    const SizedBox(height: 30),

                    _sectionHeading(
                      number: _mode == LadderMode.versus ? '04' : '03',
                      title: 'Маршрут',
                      subtitle: 'Настрой рост нагрузки',
                    ),
                    const SizedBox(height: 15),
                    _directionRow(),
                    const SizedBox(height: 12),
                    _rungsRow(),

                    const SizedBox(height: 30),

                    _sectionHeading(
                      number: _mode == LadderMode.versus ? '05' : '04',
                      title: 'Правила',
                      subtitle: 'Что произойдёт при неудаче',
                    ),
                    const SizedBox(height: 15),
                    _failRuleBlock(),

                    if (_mode == LadderMode.versus) ...[
                      const SizedBox(height: 14),
                      _judgeToggle(),
                    ],

                    const SizedBox(height: 30),
                    _forecastCard(forecast),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Кнопка запуска больше не находится внутри длинного списка.
        // Она всегда доступна независимо от позиции прокрутки.
        bottomNavigationBar: _bottomAction(),
      ),
    );
  }

  // HEADER

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      child: Row(
        children: [
          _RoundIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
            tooltip: 'Назад',
          ),
          const Spacer(),
          const Text(
            'TRAINING MODE',
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const Spacer(),
          _RoundIconButton(
            icon: Icons.insights_rounded,
            onTap: () => ladderPush(
              context,
              const LadderStatsScreen(),
            ),
            tooltip: 'Статистика',
            filled: true,
          ),
        ],
      ),
    );
  }

  Widget _intro() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: _lime,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'ZAL / LADDER',
              style: TextStyle(
                color: _sage,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Лесенка',
          style: TextStyle(
            color: _ink,
            fontSize: 43,
            fontWeight: FontWeight.w900,
            height: 1,
            letterSpacing: -2.2,
          ),
        ),
        const SizedBox(height: 11),
        const Text(
          'Каждая ступень — немного больше работы. '
              'Настрой свой маршрут и проверь предел.',
          style: TextStyle(
            color: _muted,
            fontSize: 13,
            height: 1.55,
          ),
        ),
      ],
    );
  }

  // RESUME

  Widget _resumeBanner(LadderProvider ladder) {
    final s = ladder.active!;

    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => ladderPush(
          context,
          LadderSessionScreen(sessionId: s.id),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _lime.withValues(alpha: .35),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _lime.withValues(alpha: .10),
                _surface,
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _lime.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  s.exercise.emoji,
                  style: const TextStyle(fontSize: 23),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'НЕЗАВЕРШЁННАЯ СЕССИЯ',
                      style: TextStyle(
                        color: _lime,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${s.exercise.title} · ступень ${s.currentRung}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.play_circle_fill_rounded,
                color: _lime,
                size: 29,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // SECTION HEADING

  Widget _sectionHeading({
    required String number,
    required String title,
    required String subtitle,
    String? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 25,
          child: Text(
            number,
            style: const TextStyle(
              color: _lime,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: .5,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.55,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: _lime.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              trailing,
              style: const TextStyle(
                color: _lime,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
      ],
    );
  }

  // EXERCISES

  Widget _exerciseGrid(LadderProvider ladder) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: LadderExercise.values.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 118,
      ),
      itemBuilder: (_, i) {
        final ex = LadderExercise.values[i];
        final selected = ex == _exercise;
        final stats = ladder.statsFor(ex);
        final accent = lInkAccent(ex.accent);

        return _ExerciseTile(
          exercise: ex,
          selected: selected,
          accent: accent,
          record: stats.isEmpty
              ? 'НЕТ РЕКОРДА'
              : 'РЕКОРД ${stats.bestRung} · ${stats.sessions} '
              '${lPlural(stats.sessions, "СЕССИЯ", "СЕССИИ", "СЕССИЙ")}',
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _exercise = ex);
          },
        );
      },
    );
  }

  // MODE

  Widget _modeRow() {
    return Row(
      children: LadderMode.values.map((mode) {
        final selected = mode == _mode;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: mode == LadderMode.solo ? 10 : 0,
            ),
            child: _ModeTile(
              mode: mode,
              selected: selected,
              onTap: () => _setMode(mode),
            ),
          ),
        );
      }).toList(),
    );
  }

  // PLAYERS

  Widget _playersBlock() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 9,
            children: _players.map((player) {
              return _PlayerChip(
                player: player,
                isOwner: player.isOwner,
                onRemove: player.isOwner
                    ? null
                    : () => _removePlayer(player.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  onSubmitted: (_) => _addPlayer(),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  cursorColor: _lime,
                  decoration: InputDecoration(
                    hintText: 'Имя участника',
                    hintStyle: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: _bg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 15,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(
                        color: _lime,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              _RoundIconButton(
                icon: Icons.person_add_alt_rounded,
                onTap: _addPlayer,
                filled: true,
                tooltip: 'Добавить участника',
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: _muted,
                size: 14,
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Первый участник — ты. В дневник тренировок '
                      'записываются только твои повторы.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ROUTE

  Widget _directionRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: LadderDirection.values.map((direction) {
        return _ChoicePill(
          label: direction.title,
          selected: direction == _direction,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _direction = direction;

              if (_topRung < _startRung) {
                _topRung = _startRung;
              }
            });
          },
        );
      }).toList(),
    );
  }

  Widget _rungsRow() {
    // Важно: здесь CrossAxisAlignment.start, а не stretch.
    // ListView не задаёт конечную высоту своим дочерним элементам.
    if (_direction == LadderDirection.up) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _StepperPanel(
              label: 'СТАРТ',
              value: _startRung,
              min: 1,
              max: 20,
              onChanged: (v) {
                setState(() {
                  _startRung = v;
                  if (_topRung < _startRung) {
                    _topRung = _startRung;
                  }
                });
              },
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: _RouteInfoPanel(
              label: 'БЕЗ ВЕРШИНЫ',
              description: 'Идём вверх, пока хватает сил',
            ),
          ),
        ],
      );
    }

    if (_direction == LadderDirection.down) {
      return _StepperPanel(
        label: 'НАЧАТЬ С',
        value: _topRung,
        min: _startRung,
        max: 50,
        onChanged: (v) => setState(() => _topRung = v),
        fullWidth: true,
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _StepperPanel(
            label: 'СТАРТ',
            value: _startRung,
            min: 1,
            max: 20,
            onChanged: (v) {
              setState(() {
                _startRung = v;
                if (_topRung < _startRung) {
                  _topRung = _startRung;
                }
              });
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StepperPanel(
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

  // FAIL RULE

  Widget _failRuleBlock() {
    final rules = LadderFailRule.values.where(
          (rule) =>
      _mode == LadderMode.versus ||
          rule != LadderFailRule.eliminate,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: rules.map((rule) {
            return _ChoicePill(
              label: rule.title,
              selected: rule == _failRule,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _failRule = rule);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.rule_rounded,
                color: _sage,
                size: 17,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _failRule.hint,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_failRule == LadderFailRule.lives) ...[
          const SizedBox(height: 13),
          _StepperPanel(
            label: 'ЖИЗНИ НА УЧАСТНИКА',
            value: _lives,
            min: 1,
            max: 9,
            onChanged: (v) => setState(() => _lives = v),
            fullWidth: true,
          ),
        ],
      ],
    );
  }

  // JUDGE

  Widget _judgeToggle() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _judged = !_judged);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _judged
              ? _lime.withValues(alpha: .08)
              : _surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: _judged
                ? _lime.withValues(alpha: .35)
                : _line,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _judged
                    ? _lime.withValues(alpha: .13)
                    : _surface2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.gavel_rounded,
                color: _judged ? _lime : _muted,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Судья отмечает повторы',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Сессия будет отмечена как проверенная',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 23,
              height: 23,
              decoration: BoxDecoration(
                color: _judged ? _lime : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: _judged ? _lime : _muted,
                  width: 1.3,
                ),
              ),
              child: _judged
                  ? const Icon(
                Icons.check_rounded,
                size: 16,
                color: _bg,
              )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // FORECAST

  Widget _forecastCard(LadderForecast forecast) {
    final players = _mode == LadderMode.solo ? 1 : _players.length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _exercise.accent.withValues(alpha: .32),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _exercise.accent.withValues(alpha: .12),
            _surface,
            _surface,
          ],
          stops: const [0, .48, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'ПРОГНОЗ ТРЕНИРОВКИ',
                style: TextStyle(
                  color: _sage,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _bg.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${forecast.rungs} '
                      '${lPlural(forecast.rungs, "СТУПЕНЬ", "СТУПЕНИ", "СТУПЕНЕЙ")}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _ForecastValue(
                  value: '${forecast.repsPerPlayer}',
                  label: 'ТВОИ ПОВТОРЫ',
                  color: _exercise.accent,
                ),
              ),
              Expanded(
                child: _ForecastValue(
                  value: '≈${(forecast.seconds / 60).round()}',
                  label: 'МИНУТ',
                ),
              ),
              Expanded(
                child: _ForecastValue(
                  value: '${forecast.repsPerPlayer * players}',
                  label: 'ВСЕГО',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: _line),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.insights_rounded,
                color: _sage,
                size: 15,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _mode == LadderMode.solo
                      ? 'Прогноз рассчитан на прохождение выбранного '
                      'маршрута. Фактическое время зависит от отдыха '
                      'и скорости выполнения.'
                      : 'В общей сумме учтены все участники. '
                      'Пока другие выполняют подход, ты восстанавливаешься.',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // FIXED BOTTOM ACTION

  Widget _bottomAction() {
    return Container(
      decoration: BoxDecoration(
        color: _bg,
        border: Border(
          top: BorderSide(
            color: _line.withValues(alpha: .8),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!_canStart && !_starting)
                const Padding(
                  padding: EdgeInsets.only(bottom: 9),
                  child: Text(
                    'Для соревнования нужно минимум два участника',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _coral,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: _canStart ? 1 : .45,
                child: Material(
                  color: _lime,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: _canStart ? _start : null,
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 57,
                      width: double.infinity,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_starting)
                            const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _bg,
                              ),
                            )
                          else
                            const Icon(
                              Icons.play_arrow_rounded,
                              color: _bg,
                              size: 23,
                            ),
                          const SizedBox(width: 10),
                          Text(
                            _starting
                                ? 'ПОДГОТАВЛИВАЕМ...'
                                : 'НАЧАТЬ ЛЕСЕНКУ',
                            style: const TextStyle(
                              color: _bg,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                            ),
                          ),
                          if (!_starting) ...[
                            const SizedBox(width: 10),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: _bg,
                              size: 18,
                            ),
                          ],
                        ],
                      ),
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
}

// COMPONENTS

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool filled;

  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? const Color(0xFFD4FF83) : const Color(0xFF141A17),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 43,
            height: 43,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: filled
                    ? const Color(0xFFD4FF83)
                    : const Color(0xFF29332D),
              ),
            ),
            child: Icon(
              icon,
              size: 19,
              color: filled
                  ? const Color(0xFF090C0B)
                  : const Color(0xFFF2F5EF),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  final LadderExercise exercise;
  final bool selected;
  final Color accent;
  final String record;
  final VoidCallback onTap;

  const _ExerciseTile({
    required this.exercise,
    required this.selected,
    required this.accent,
    required this.record,
    required this.onTap,
  });

  static const Color _surface = Color(0xFF141A17);
  static const Color _ink = Color(0xFFF2F5EF);
  static const Color _muted = Color(0xFF87938A);
  static const Color _line = Color(0xFF29332D);
  static const Color _lime = Color(0xFFD4FF83);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? accent.withValues(alpha: .13) : _surface,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: selected ? accent.withValues(alpha: .65) : _line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    exercise.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 21,
                    height: 21,
                    decoration: BoxDecoration(
                      color: selected ? _lime : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? _lime : _line,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                      Icons.check_rounded,
                      color: Color(0xFF090C0B),
                      size: 14,
                    )
                        : null,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                exercise.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.3,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                record,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? accent : _muted,
                  fontSize: 7.5,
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

class _ModeTile extends StatelessWidget {
  final LadderMode mode;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  static const Color _surface = Color(0xFF141A17);
  static const Color _ink = Color(0xFFF2F5EF);
  static const Color _muted = Color(0xFF87938A);
  static const Color _line = Color(0xFF29332D);
  static const Color _lime = Color(0xFFD4FF83);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF253329) : _surface,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: selected ? _lime.withValues(alpha: .45) : _line,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    mode.emoji,
                    style: const TextStyle(fontSize: 23),
                  ),
                  const Spacer(),
                  if (selected)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: _lime,
                      size: 17,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                mode.title,
                style: TextStyle(
                  color: selected ? _lime : _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                mode.hint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 9,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerChip extends StatelessWidget {
  final LadderPlayer player;
  final bool isOwner;
  final VoidCallback? onRemove;

  const _PlayerChip({
    required this.player,
    required this.isOwner,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final color = isOwner
        ? const Color(0xFFD4FF83)
        : player.color;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 9, 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: .32),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            player.emoji,
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(width: 7),
          Text(
            isOwner ? '${player.name} · ты' : player.name,
            style: TextStyle(
              color: isOwner
                  ? const Color(0xFFD4FF83)
                  : const Color(0xFFF2F5EF),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onRemove,
              child: const Icon(
                Icons.close_rounded,
                size: 14,
                color: Color(0xFFE58C72),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const lime = Color(0xFFD4FF83);
    const ink = Color(0xFFF2F5EF);
    const muted = Color(0xFF87938A);
    const line = Color(0xFF29332D);
    const surface = Color(0xFF141A17);

    return Material(
      color: selected ? lime.withValues(alpha: .12) : surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? lime.withValues(alpha: .55) : line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: lime,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? lime : ink,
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

class _StepperPanel extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool fullWidth;

  const _StepperPanel({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF141A17),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFF29332D),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF87938A),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: .8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _StepButton(
                icon: Icons.remove_rounded,
                enabled: value > min,
                onTap: () => onChanged(value - 1),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$value',
                    style: const TextStyle(
                      color: Color(0xFFF2F5EF),
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ),
              _StepButton(
                icon: Icons.add_rounded,
                enabled: value < max,
                onTap: () => onChanged(value + 1),
                filled: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RouteInfoPanel extends StatelessWidget {
  final String label;
  final String description;

  const _RouteInfoPanel({
    required this.label,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF141A17),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFF29332D),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8DAA91),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFFF2F5EF),
              fontSize: 11,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final bool filled;

  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    const lime = Color(0xFFD4FF83);

    return Material(
      color: filled && enabled
          ? lime
          : const Color(0xFF1B241F),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 17,
            color: !enabled
                ? const Color(0xFF465149)
                : filled
                ? const Color(0xFF090C0B)
                : const Color(0xFFF2F5EF),
          ),
        ),
      ),
    );
  }
}

class _ForecastValue extends StatelessWidget {
  final String value;
  final String label;
  final Color? color;

  const _ForecastValue({
    required this.value,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color ?? const Color(0xFFF2F5EF),
              fontSize: 27,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF87938A),
            fontSize: 7,
            fontWeight: FontWeight.w900,
            letterSpacing: .7,
          ),
        ),
      ],
    );
  }
}
