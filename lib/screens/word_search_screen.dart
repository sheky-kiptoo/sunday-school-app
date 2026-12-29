import 'dart:math';
import 'package:flutter/material.dart';
import '../services/kids_service.dart';

class WordSearchScreen extends StatefulWidget {
  final KidsGroup group;
  final String words; // "Shepherd, Sheep, Lord"

  const WordSearchScreen({super.key, required this.group, required this.words});

  static int sizeFor(int classId) => classId == 1 ? 7 : classId == 2 ? 9 : 11;
  static int maxWordsFor(int classId) => classId == 1 ? 4 : classId == 2 ? 6 : 8;

  // Capital letters only, 3 or more letters, and short enough to fit the grid
  static List<String> parseWords(String raw, int maxLen) {
    final seen = <String>{};
    final out = <String>[];
    for (final part in raw.split(RegExp(r'[,\n;]'))) {
      final w = part.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
      if (w.length < 3 || w.length > maxLen) continue;
      if (seen.add(w)) out.add(w);
    }
    return out;
  }

  static int countFor(String raw, int classId) {
    final n = parseWords(raw, sizeFor(classId)).length;
    return min(n, maxWordsFor(classId));
  }

  @override
  State<WordSearchScreen> createState() => _WordSearchScreenState();
}

class _WordSearchScreenState extends State<WordSearchScreen> {
  // row step, column step: right, down, diagonal, then the backwards ones
  static const dirs = [
    [0, 1], [1, 0], [1, 1], [0, -1], [-1, 0], [-1, -1], [1, -1], [-1, 1],
  ];
  static const markers = [
    Color(0xFFFFD54F), Color(0xFF81C784), Color(0xFF64B5F6), Color(0xFFF48FB1),
    Color(0xFFBA68C8), Color(0xFFFF8A65), Color(0xFF4DD0E1), Color(0xFFAED581),
  ];
  static const startMessage = 'Tap the first letter of a word, then its last letter.';

  final random = Random();
  late int size;
  List<List<String>> grid = [];
  List<String> words = [];
  final Set<String> found = {};
  final Map<int, int> markerOf = {}; // cell number -> colour number
  int? start;
  String message = startMessage;

  @override
  void initState() {
    super.initState();
    newPuzzle();
  }

  void newPuzzle() {
    final level = widget.group.id;
    size = WordSearchScreen.sizeFor(level);
    final dirCount = level == 1 ? 2 : level == 2 ? 3 : 8;

    final candidates = WordSearchScreen.parseWords(widget.words, size)
      ..shuffle(random);
    final chosen = candidates.take(WordSearchScreen.maxWordsFor(level)).toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    final g = List.generate(size, (_) => List.filled(size, ''));
    final placed = <String>[];

    for (final w in chosen) {
      final n = w.length;
      var done = false;
      for (var attempt = 0; attempt < 300 && !done; attempt++) {
        final d = dirs[random.nextInt(dirCount)];
        final dr = d[0];
        final dc = d[1];
        final rMin = dr == -1 ? n - 1 : 0;
        final rMax = dr == 1 ? size - n : size - 1;
        final cMin = dc == -1 ? n - 1 : 0;
        final cMax = dc == 1 ? size - n : size - 1;
        if (rMax < rMin || cMax < cMin) continue;
        final r0 = rMin + random.nextInt(rMax - rMin + 1);
        final c0 = cMin + random.nextInt(cMax - cMin + 1);

        var fits = true;
        for (var i = 0; i < n; i++) {
          final cell = g[r0 + dr * i][c0 + dc * i];
          if (cell.isNotEmpty && cell != w[i]) {
            fits = false;
            break;
          }
        }
        if (!fits) continue;
        for (var i = 0; i < n; i++) {
          g[r0 + dr * i][c0 + dc * i] = w[i];
        }
        placed.add(w);
        done = true;
      }
    }

    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (g[r][c].isEmpty) g[r][c] = letters[random.nextInt(letters.length)];
      }
    }

    grid = g;
    words = placed..sort();
    found.clear();
    markerOf.clear();
    start = null;
    message = startMessage;
  }

  void tap(int r, int c) {
    final cell = r * size + c;
    if (start == null) {
      setState(() => start = cell);
      return;
    }
    final sr = start! ~/ size;
    final sc = start! % size;
    if (sr == r && sc == c) {
      setState(() => start = null);
      return;
    }
    final dr = r - sr;
    final dc = c - sc;
    final straight = dr == 0 || dc == 0 || dr.abs() == dc.abs();
    if (!straight) {
      setState(() => start = cell); // not a straight line, so start again here
      return;
    }

    final steps = max(dr.abs(), dc.abs());
    final cells = [
      for (var i = 0; i <= steps; i++)
        (sr + dr.sign * i) * size + (sc + dc.sign * i),
    ];
    final text = cells.map((x) => grid[x ~/ size][x % size]).join();
    final backwards = text.split('').reversed.join();

    String? hit;
    for (final w in words) {
      if (found.contains(w)) continue;
      if (w == text || w == backwards) {
        hit = w;
        break;
      }
    }

    setState(() {
      start = null;
      if (hit != null) {
        found.add(hit);
        for (final x in cells) {
          markerOf[x] = (found.length - 1) % markers.length;
        }
        message = 'You found $hit! ⭐';
      } else {
        message = 'Not one of the words. Try again! 💪';
      }
    });
  }

  Widget cellView(int r, int c, double cell) {
    final i = r * size + c;
    final marker = markerOf[i];
    final isStart = start == i;
    final g = widget.group;
    return GestureDetector(
      onTap: () => tap(r, c),
      child: Container(
        width: cell,
        height: cell,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: marker != null
              ? markers[marker]
              : isStart
                  ? g.color.withValues(alpha: 0.35)
                  : Colors.white,
          border: Border.all(
            color: isStart ? g.color : const Color(0xFFE0E0E0),
            width: isStart ? 2.5 : 1,
          ),
        ),
        child: Text(
          grid[r][c],
          style: TextStyle(
            fontSize: cell * 0.5,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF263238),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    final done = words.isNotEmpty && found.length == words.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: g.color,
        foregroundColor: g.onColor,
        title: const Text('Word search'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: words.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No puzzle for this lesson yet 😊',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      done ? 'You found them all! 🎉' : message,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, c) {
                        final cell = min(46.0, c.maxWidth / size);
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var r = 0; r < size; r++)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var col = 0; col < size; col++)
                                      cellView(r, col, cell),
                                  ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final w in words)
                          Chip(
                            backgroundColor:
                                found.contains(w) ? const Color(0xFFD5F0DC) : null,
                            label: Text(
                              w,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                decoration: found.contains(w)
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => setState(newPuzzle),
                      child: const Text('New puzzle'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}