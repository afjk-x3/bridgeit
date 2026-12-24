import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../audio/background_music.dart';
import '../audio/voice.dart';
import '../content/models.dart';
import '../progress/progress_store.dart';
import '../progress/results_store.dart';
import 'start_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/level_app_bar.dart';
import '../widgets/level_clock.dart';
import '../widgets/montage_player.dart';
import '../widgets/place_map.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/unlock_code_form.dart';

enum _Step {
  tollGate,
  crossed,
  map,
  montage,
  goodbye,
  instructions,
  code,
  ending,
}

/// Level 3: pass the toll gate, choose a place, watch its montage, write a
/// travelogue entry on paper, then enter the teacher's code.
class Level3Screen extends StatefulWidget {
  const Level3Screen({super.key});

  @override
  State<Level3Screen> createState() => _Level3ScreenState();
}

class _Level3ScreenState extends State<Level3Screen> {
  late final Level3Content _content;
  final _clock = LevelClock();
  _Step _step = _Step.tollGate;
  Place? _place;
  // The montage was opened with Watch again, so it leads back to the
  // instructions.
  bool _replaying = false;
  bool _saving = false;
  // An entry typed in an older version: never shown, but not thrown away.
  String _draft = '';

  @override
  void initState() {
    super.initState();
    _content = context.read<GameContent>().level3;
    // A student who has watched a place's montage picks up at the
    // instructions, where they can still choose another place.
    final resume = context.read<ResultsStore>().level3Resume;
    final held = _content.places.where((p) => p.id == resume?.placeId);
    if (held.isNotEmpty) {
      _place = held.first;
      _draft = resume!.draft;
      _step = _Step.instructions;
    } else if (resume != null) {
      // The held place was removed from the app. Keep the student's draft:
      // they choose a new place, and the draft is held with it.
      _draft = resume.draft;
    }
  }

  void _hold() => context.read<ResultsStore>().saveLevel3Resume(
    Level3Resume(placeId: _place!.id, draft: _draft),
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _go(_Step step) => setState(() => _step = step);

  /// Whether [code] is the teacher's code. The right one saves the level.
  bool _submit(String code) {
    // A second tap while saving must not save again or show the error.
    if (_saving) return true;
    if (code.trim().toUpperCase() !=
        _content.completionCode.trim().toUpperCase()) {
      return false;
    }
    _complete();
    return true;
  }

  Future<void> _complete() async {
    _saving = true;
    final progress = context.read<ProgressStore>();
    final results = context.read<ResultsStore>();
    try {
      await results.saveResult(3, {
        'place': _place!.name,
        'activeMs': _clock.elapsedMs,
      });
      await results.markLevel3Done(_place!.id);
      await progress.markCompleted(3);
      await results.clearLevel3Resume();
      if (mounted) _go(_Step.ending);
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Back on the code screen or a replay returns to the instructions, not
    // the menu.
    return PopScope(
      canPop: _step != _Step.code && !(_step == _Step.montage && _replaying),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_Step.instructions);
      },
      child: Scaffold(
        appBar: _step == _Step.montage
            ? levelAppBar(
                context,
                3,
                _place!.name,
                kicker: 'LEVEL 3',
                dark: true,
              )
            : levelAppBar(
                context,
                3,
                'Travelogue',
                journey: _step != _Step.ending,
              ),
        body: SafeArea(child: _buildStep()),
      ),
    );
  }

  Widget _buildStep() => switch (_step) {
    _Step.tollGate => VoiceClips(
      const [19],
      child: _Story(
        scene: true,
        picture: 'assets/images/scenes/toll_gate.svg',
        pictureLabel:
            'Through the windshield, a toll booth with an attendant handing '
            'out a ticket, and a striped barrier across the lane',
        lines: const [
          "We've finally arrived at the toll gate. Are you ready to pass "
              'through?',
        ],
        button: 'Next',
        onPressed: () => _go(_Step.crossed),
      ),
    ),
    _Step.crossed => VoiceClips(
      const [20],
      child: _Story(
        footer: const BridgeStrip(crossed: true),
        picture: 'assets/images/girl_drive.svg',
        pictureLabel: 'Your guide, driving',
        lines: const [
          'I have finally crossed the bridge! Thank you, Bridge Builder! Now, '
              "let's go explore, shall we?",
        ],
        button: 'Proceed',
        onPressed: () => _go(_Step.map),
      ),
    ),
    _Step.map => _buildMap(),
    _Step.montage => MusicHold(
      child: MontagePlayer(
        place: _place!,
        musicAsset: _content.musicAsset,
        passed: _replaying,
        onDone: () => _go(_replaying ? _Step.instructions : _Step.goodbye),
        onMap: () => _go(_Step.map),
        onPassed: _hold,
      ),
    ),
    _Step.goodbye => VoiceClips(
      const [21, 22],
      child: _Story(
        picture: 'assets/images/girl_journal.svg',
        pictureLabel: 'Your guide, holding her journal',
        lines: const [
          'Thank you so much for joining me in this amazing experience!',
          "I'll never forget this experience. I'll definitely write about it in "
              'my travelogue journal. I hope you will too.',
        ],
        button: 'Next',
        onPressed: () => _go(_Step.instructions),
      ),
    ),
    _Step.instructions => VoiceClips(const [23], child: _buildInstructions()),
    _Step.code => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: CodeForm(
          prompt: 'Enter the code from your teacher to finish the level',
          button: 'Submit',
          onSubmit: _submit,
        ),
      ),
    ),
    _Step.ending => VoiceClips(const [24, 25, 26], child: _buildEnding()),
  };

  /// Places already written about. An older install kept only the name of
  /// its first place, so that one counts too.
  Set<String> _finishedPlaces() {
    final results = context.read<ResultsStore>();
    final first = (results.results['3'] as Map?)?['place'];
    return {
      ...results.level3Done,
      for (final place in _content.places)
        if (place.name == first) place.id,
    };
  }

  Widget _buildMap() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              children: [
                Text(
                  "LET'S EXPLORE TOGETHER!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.card,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Choose a place you want to go.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.sky,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: PlaceMap(
              places: _content.places,
              finished: _finishedPlaces(),
              onChosen: (place) => setState(() {
                _place = place;
                _replaying = false;
                _step = _Step.montage;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    final rules = _content.travelogue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SvgPicture.asset(
                      'assets/images/girl_journal.svg',
                      height: 170,
                      semanticsLabel: 'Your guide, holding her journal',
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: SpeechBubble(
                          "Now it's your turn to write about our trip! Here "
                          'is what your entry needs.',
                          strong: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'YOUR PLACE',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _place!.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => _go(_Step.map),
                          child: const Text(
                            'Choose another place',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _EntryNeeds(rules),
                const SizedBox(height: 12),
                const Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'INSTRUCTIONS',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text:
                                    'On the answer sheet from your teacher, '
                                    'write a travelogue entry describing your '
                                    'travelling experience. Include ',
                              ),
                              TextSpan(text: 'where you went', style: _topic),
                              TextSpan(text: ', the '),
                              TextSpan(
                                text: 'activities you enjoyed',
                                style: _topic,
                              ),
                              TextSpan(text: ', the '),
                              TextSpan(text: 'sights you saw', style: _topic),
                              TextSpan(text: ', '),
                              TextSpan(text: 'how you felt', style: _topic),
                              TextSpan(text: ' during the trip, and the '),
                              TextSpan(
                                text: 'lessons or memories',
                                style: _topic,
                              ),
                              TextSpan(
                                text:
                                    ' you took away. Submit your answer sheet '
                                    'to your teacher, then enter the code your '
                                    'teacher gives you.',
                              ),
                            ],
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _replaying = true;
                    _step = _Step.montage;
                  }),
                  child: const Text('Watch again', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => _go(_Step.code),
                  child: const Text('Next'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnding() {
    return Stack(
      fit: StackFit.expand,
      children: [
        SvgPicture.asset(
          'assets/images/scenes/ending.svg',
          fit: BoxFit.cover,
          alignment: Alignment.bottomCenter,
          excludeFromSemantics: true,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SvgPicture.asset(
                      'assets/images/logo.svg',
                      height: 80,
                      semanticsLabel: 'BridgeIt logo',
                    ),
                    const SizedBox(height: 8),
                    const _LevelSigns(),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SvgPicture.asset(
                          'assets/images/girl_wave.svg',
                          width: 130,
                          semanticsLabel: 'Your guide, waving goodbye',
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SpeechBubble(
                                'Congratulations, Bridge Builder! We have '
                                'finally reached the end of our journey. I '
                                'hope you had a fantastic trip and learned a '
                                'lot along the way!',
                              ),
                              SpeechBubble(
                                'May this adventure inspire you to build '
                                'strong, coherent sentences using '
                                'coordinating conjunctions wherever your '
                                'writing takes you.',
                              ),
                              SpeechBubble(
                                'Thank you for traveling with me!',
                                strong: true,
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
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                border: Border(top: BorderSide(color: AppColors.ink, width: 3)),
              ),
              child: OutlinedButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to levels'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Three small road signs, one per finished level.
class _LevelSigns extends StatelessWidget {
  const _LevelSigns();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Level 1, Level 2 and Level 3 complete',
      excludeSemantics: true,
      // Large text on a narrow phone is a few pixels too wide.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            for (final level in [1, 2, 3])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightTeal,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.ink, width: 2),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'LEVEL $level',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.check,
                            size: 14,
                            color: AppColors.ink,
                          ),
                        ],
                      ),
                    ),
                    Container(width: 3, height: 10, color: AppColors.ink),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Story extends StatelessWidget {
  const _Story({
    required this.picture,
    required this.pictureLabel,
    required this.lines,
    required this.button,
    required this.onPressed,
    this.scene = false,
    this.footer,
  });

  final String picture;
  final String pictureLabel;
  final List<String> lines;
  final String button;
  final VoidCallback onPressed;

  /// [picture] is a full-screen windshield scene, not the guide.
  final bool scene;

  /// Drawn full width under the story, above the button.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    if (scene) {
      return Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            picture,
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            semanticsLabel: pictureLabel,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in lines) SpeechBubble(line, strong: true),
              ],
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(120, 52),
                backgroundColor: AppColors.lightTeal,
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.ink, width: 2),
              ),
              onPressed: onPressed,
              child: Text(button),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SvgPicture.asset(
                    picture,
                    height: 220,
                    semanticsLabel: pictureLabel,
                  ),
                  const SizedBox(height: 12),
                  for (final (i, line) in lines.indexed)
                    SpeechBubble(line, strong: i == lines.length - 1),
                ],
              ),
            ),
          ),
        ),
        ?footer,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: FilledButton(onPressed: onPressed, child: Text(button)),
        ),
      ],
    );
  }
}

// The topics in the instructions, matching the "Write about" chips.
const _topic = TextStyle(
  fontWeight: FontWeight.w800,
  color: AppColors.tealText,
);
const _conjunctions = ['for', 'and', 'nor', 'but', 'or', 'yet', 'so'];

/// The three things a travelogue is checked for, each with its number
/// picked out, and an example of a comma and conjunction joining clauses.
class _EntryNeeds extends StatelessWidget {
  const _EntryNeeds(this.rules);

  final TravelogueRules rules;

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.35,
    );
    const strong = TextStyle(fontWeight: FontWeight.w900);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'YOUR ENTRY NEEDS',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 10),
            _Need(
              1,
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '${rules.minSentences} to ${rules.maxSentences} '
                          'sentences',
                      style: strong,
                    ),
                    const TextSpan(text: ', each ending with . ! or ?'),
                  ],
                ),
                style: base,
              ),
            ),
            _Need(
              2,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'at least '),
                        TextSpan(
                          text:
                              '${rules.minConjunctions} coordinating '
                              'conjunctions',
                          style: strong,
                        ),
                        const TextSpan(text: ' joining two clauses:'),
                      ],
                    ),
                    style: base,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final word in _conjunctions)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.lightTeal,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.ink),
                          ),
                          child: Text(
                            word,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            _Need(
              3,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'a '),
                        TextSpan(
                          text: 'comma',
                          style: strong.copyWith(color: AppColors.accent),
                        ),
                        const TextSpan(text: ' before each conjunction, like:'),
                      ],
                    ),
                    style: base,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.note,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Semantics(
                      label:
                          'Example: The sand was hot, but the wind was cool.',
                      excludeSemantics: true,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'The sand was hot'),
                            TextSpan(
                              text: ',',
                              style: strong.copyWith(
                                color: AppColors.accent,
                                fontSize: 22,
                              ),
                            ),
                            TextSpan(
                              text: ' but',
                              style: strong.copyWith(color: AppColors.cliff),
                            ),
                            const TextSpan(text: ' the wind was cool.'),
                          ],
                        ),
                        style: base.copyWith(fontSize: 17),
                      ),
                    ),
                  ),
                ],
              ),
              last: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// One numbered line of [_EntryNeeds].
class _Need extends StatelessWidget {
  const _Need(this.number, this.child, {this.last = false});

  final int number;
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.ink,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: const TextStyle(
              color: AppColors.card,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: child),
      ],
    ),
  );
}
