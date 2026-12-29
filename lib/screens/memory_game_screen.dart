import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

class _Piece {
  final String before; // punctuation in front, such as an opening quote
  final String word;
  final String after; // punctuation after, such as a comma

  const _Piece(this.before, this.word, this.after);
}

class MemoryGameScreen extends StatefulWidget {
  final String verse;
  final int classId; // 1, 2 or 3 decides how hard the game is

  const MemoryGameScreen({
    super.key,
    required this.verse,
    required this.classId,
  });

  @override
  State<MemoryGameScreen> createState() => _MemoryGameScreenState();
}

class _MemoryGameScreenState extends State<MemoryGameScreen> {
  static const verseStyle = TextStyle(fontSize: 24, height: 1.3);

  final random = Random();
  String reference = '';
  List<_Piece> pieces = [];
  List<int> blankAt = []; // which words of the verse are hidden
  List<String> bank = []; // the words to choose from
  List<int?> filled = []; // for each blank: which bank word, or null
  bool checked = false;

  @override
  void initState() {
    super.initState();
    parseVerse();
    newRound();
  }

  // "The Lord is my shepherd. (Psalm 23:1)" -> words + the reference
  void parseVerse() {
    var text = widget.verse.trim();
    final ref = RegExp(r'\(([^)]*)\)\s*$').firstMatch(text);
    if (ref != null) {
      reference = ref.group(1)!.trim();
      text = text.substring(0, ref.start).trim();
    }
    final split = RegExp(r'^([^\p{L}]*)(.*?)([^\p{L}]*)$', unicode: true);
    pieces = [];
    for (final token in text.split(RegExp(r'\s+'))) {
      if (token.isEmpty) continue;
      final m = split.firstMatch(token)!;
      pieces.add(_Piece(m.group(1)!, m.group(2)!, m.group(3)!));
    }
  }

  void newRound() {
    // Younger children get fewer blanks and no wrong choices
    final level = widget.classId == 1
        ? 2
        : widget.classId == 2
        ? 3
        : 5;

    final candidates = <int>[
      for (var i = 0; i < pieces.length; i++)
        if (pieces[i].word.length >= 4) i,
    ];
    if (candidates.isEmpty) {
      for (var i = 0; i < pieces.length; i++) {
        if (pieces[i].word.length >= 2) candidates.add(i);
      }
    }
    candidates.shuffle(random);

    final limit = max(1, (pieces.length / 2).ceil());
    final count = min(min(level, candidates.length), limit);
    blankAt = candidates.take(count).toList()..sort();

    final answers = [for (final i in blankAt) pieces[i].word];
    final extras = <String>[];
    if (widget.classId != 1) {
      final others = [
        for (var i = 0; i < pieces.length; i++)
          if (!blankAt.contains(i) && pieces[i].word.length >= 3)
            pieces[i].word,
      ]..shuffle(random);
      for (final w in others) {
        if (extras.length >= 2) break;
        final lower = w.toLowerCase();
        final taken =
            answers.any((a) => a.toLowerCase() == lower) ||
            extras.any((e) => e.toLowerCase() == lower);
        if (!taken) extras.add(w);
      }
    }

    bank = [...answers, ...extras]..shuffle(random);
    filled = List<int?>.filled(blankAt.length, null);
    checked = false;
  }

  bool get allFilled => !filled.contains(null);

  bool isCorrect(int slot) {
    final b = filled[slot];
    if (b == null) return false;
    return bank[b].toLowerCase() == pieces[blankAt[slot]].word.toLowerCase();
  }

  bool get allCorrect =>
      allFilled && List.generate(blankAt.length, isCorrect).every((c) => c);

  void pick(int bankIndex) {
    if (filled.contains(bankIndex)) return;
    final slot = filled.indexOf(null);
    if (slot == -1) return;
    setState(() {
      filled[slot] = bankIndex;
      checked = false;
    });
  }

  void clearSlot(int slot) {
    if (filled[slot] == null) return;
    setState(() {
      filled[slot] = null;
      checked = false;
    });
  }

  Widget slot(int s) {
    final b = filled[s];
    var fill = AppColors.field;
    var border = AppColors.navy.withValues(alpha: 0.4);
    if (checked && b != null) {
      final ok = isCorrect(s);
      fill = ok
          ? AppColors.navy.withValues(alpha: 0.18)
          : Colors.red.withValues(alpha: 0.15);
      border = ok ? AppColors.navy : Colors.red.shade700;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => clearSlot(s),
      child: Container(
        constraints: const BoxConstraints(minWidth: 88, minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: 2),
        ),
        child: Text(
          b == null ? '' : bank[b],
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
      ),
    );
  }

  Widget verseView() {
    final items = <Widget>[];
    for (var i = 0; i < pieces.length; i++) {
      final p = pieces[i];
      final s = blankAt.indexOf(i);
      if (s == -1) {
        items.add(Text('${p.before}${p.word}${p.after}', style: verseStyle));
      } else {
        items.add(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.before.isNotEmpty) Text(p.before, style: verseStyle),
              slot(s),
              if (p.after.isNotEmpty) Text(p.after, style: verseStyle),
            ],
          ),
        );
      }
    }
    return Wrap(
      spacing: 8,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items,
    );
  }

  Widget bankView() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < bank.length; i++)
          FilledButton(
            onPressed: filled.contains(i) ? null : () => pick(i),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
            child: Text(
              bank[i],
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final playable = blankAt.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Memory verse game')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: !playable
                ? [
                    const Text(
                      'This verse is too short for the game. Try another one! 😊',
                      style: TextStyle(fontSize: 18),
                    ),
                  ]
                : [
                    const Text(
                      'Fill in the missing words 🧩',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            verseView(),
                            if (reference.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Text(
                                reference,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Tap a word to place it. Tap a filled box to take it out.',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 10),
                    bankView(),
                    const SizedBox(height: 20),
                    if (checked)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            allCorrect
                                ? 'Well done! 🎉 You know your verse!'
                                : 'Nearly there! 💪 Tap a red box to take the '
                                      'word out and try again.',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: allCorrect
                                  ? AppColors.navy
                                  : Colors.red.shade700,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            onPressed: () => setState(newRound),
                            child: const Text('New words'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            onPressed: (allFilled && !checked)
                                ? () => setState(() => checked = true)
                                : null,
                            child: const Text(
                              'Check',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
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
}
