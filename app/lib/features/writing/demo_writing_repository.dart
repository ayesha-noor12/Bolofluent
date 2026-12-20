import 'dart:math' as math;

import '../../core/api_client.dart';
import '../../core/constants/skills.dart';
import '../../core/demo_store.dart';
import 'writing_models.dart';
import 'writing_repository.dart';

/// Writing without the server: random topics, a ~1 s "check" with feedback from simple local
/// rules (capitals, common spelling and grammar slips, punctuation), and an in-memory history.
/// A check adds XP and activity to the shared [DemoStore].
class DemoWritingRepository implements WritingRepository {
  /// Pass the app's shared store; tests get their own fresh one.
  DemoWritingRepository({DemoStore? store, this.delay = const Duration(seconds: 1), math.Random? random})
      : store = store ?? DemoStore(),
        _random = random ?? math.Random();

  final DemoStore store;
  final Duration delay;
  final math.Random _random;

  static final List<WritingTopic> topics = [
    WritingTopic(topicId: 1, level: 'A1', prompt: 'Describe your family.'),
    WritingTopic(topicId: 2, level: 'A1', prompt: 'What do you eat for breakfast?'),
    WritingTopic(topicId: 3, level: 'A2', prompt: 'Write about your last weekend.'),
    WritingTopic(topicId: 4, level: 'A2', prompt: 'Describe your favourite place in your city.'),
    WritingTopic(topicId: 5, level: 'B1', prompt: 'Write an email to a friend about a trip you took.'),
    WritingTopic(topicId: 6, level: 'B1', prompt: 'Is it better to study alone or with friends? Why?'),
    WritingTopic(topicId: 7, level: 'B2', prompt: 'Should students wear uniforms? Give your opinion.'),
  ];

  final List<SubmissionDetail> _history = [];
  int _nextId = 1;
  WritingTopic? _lastTopic;

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  @override
  Future<WritingTopic> randomTopic() async {
    final choices = topics.where((t) => t != _lastTopic).toList();
    final topic = choices[_random.nextInt(choices.length)];
    _lastTopic = topic;
    return topic;
  }

  @override
  Future<WritingResult> submit({required String text, int? topicId, String? topicText}) async {
    await _wait();
    final result = checkWriting(text);
    final topic = topicText ?? topics.where((t) => t.topicId == topicId).firstOrNull?.prompt ?? 'Free writing';
    _history.insert(
      0,
      SubmissionDetail(submissionId: _nextId++, topic: topic, text: text, createdAt: store.now(), result: result),
    );
    store.record(
      title: 'Writing: $topic',
      detail: 'Score ${result.score} · ${result.errorCount} ${result.errorCount == 1 ? 'error' : 'errors'}',
      skill: Skill.writing,
      xp: 10 + result.score ~/ 5,
      minutes: 10,
    );
    return result;
  }

  @override
  Future<List<SubmissionSummary>> history({int page = 1, int pageSize = 20}) async {
    final start = (page - 1) * pageSize;
    return [
      for (final s in _history.skip(start).take(pageSize))
        SubmissionSummary(
          submissionId: s.submissionId,
          topic: s.topic,
          score: s.result.score,
          estimatedLevel: s.result.estimatedLevel,
          errorCount: s.result.errorCount,
          warningCount: s.result.warningCount,
          createdAt: s.createdAt,
        ),
    ];
  }

  @override
  Future<SubmissionDetail> submission(int submissionId) async {
    final found = _history.where((s) => s.submissionId == submissionId).firstOrNull;
    if (found == null) throw ApiException('This writing was not found.');
    return found;
  }
}

// ---------------- The local "checker" ----------------

/// Common misspellings → the right word.
const Map<String, String> _spelling = {
  'recieve': 'receive', 'becuase': 'because', 'beacuse': 'because', 'definately': 'definitely',
  'teh': 'the', 'alot': 'a lot', 'wich': 'which', 'freind': 'friend', 'freinds': 'friends',
  'beautifull': 'beautiful', 'untill': 'until', 'tommorow': 'tomorrow', 'tomorow': 'tomorrow',
  'goverment': 'government', 'enviroment': 'environment', 'seperate': 'separate', 'wierd': 'weird',
  'thier': 'their', 'realy': 'really', 'happend': 'happened', 'begining': 'beginning',
  'occured': 'occurred', 'acommodation': 'accommodation', 'adress': 'address', 'famliy': 'family',
};

/// Grammar slips learners often make: pattern → (better, why).
final List<(RegExp, String, String)> _grammar = [
  (RegExp(r'\b(I|you|we|they) has (went|gone)\b', caseSensitive: false), r'$1 have gone',
      'Use "have gone" with I, you, we and they.'),
  (RegExp(r'\b(he|she|it) have (went|gone)\b', caseSensitive: false), r'$1 has gone',
      'Use "has gone" with he, she and it.'),
  (RegExp(r'\b(he|she|it) have\b', caseSensitive: false), r'$1 has', 'Use "has" with he, she and it.'),
  (RegExp(r'\b(I|you|we|they) has\b', caseSensitive: false), r'$1 have', 'Use "have" with I, you, we and they.'),
  (RegExp(r'\b(he|she|it) are\b', caseSensitive: false), r'$1 is', 'Use "is" with he, she and it.'),
  (RegExp(r'\b(we|they) is\b', caseSensitive: false), r'$1 are', 'Use "are" with we and they.'),
  (RegExp(r'\bI is\b'), 'I am', 'Use "am" with I.'),
  (RegExp(r'\b(has|have|did) went\b', caseSensitive: false), r'$1 gone', 'After has/have use "gone"; after did use "go".'),
  (RegExp(r'\bmore better\b', caseSensitive: false), 'better', '"Better" is already a comparative.'),
  (RegExp(r'\b(he|she|it) don\x27t\b', caseSensitive: false), r"$1 doesn't", 'Use "doesn\x27t" with he, she and it.'),
  (RegExp(r'\bin (monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b', caseSensitive: false),
      r'on $1', 'Use "on" with days of the week.'),
  (RegExp(r'\ba ([aeiou]\w*)', caseSensitive: false), r'an $1', 'Use "an" before a vowel sound.'),
];

/// Fills $1, $2 … from the match; a lone "i" becomes "I" so the fix is fully correct.
String _fill(String template, Match m) => template.replaceAllMapped(RegExp(r'\$(\d)'), (g) {
      final part = m.group(int.parse(g.group(1)!)) ?? '';
      return part == 'i' ? 'I' : part;
    });

/// Checks [text] with simple local rules and returns feedback in the same shape as the server's.
WritingResult checkWriting(String text) {
  final issues = <WritingIssue>[];

  void add(int offset, int length, String category, String severity, String message, [String? suggestion]) {
    final overlaps = issues.any((i) => offset < i.offset + i.length && i.offset < offset + length);
    if (!overlaps) {
      issues.add(WritingIssue(offset: offset, length: length, category: category, severity: severity,
          message: message, suggestion: suggestion));
    }
  }

  // Grammar first (most useful), then spelling, capitals and punctuation.
  for (final (pattern, better, why) in _grammar) {
    for (final m in pattern.allMatches(text)) {
      add(m.start, m.end - m.start, 'grammar', 'error', why, _fill(better, m));
    }
  }
  for (final m in RegExp(r"[A-Za-z']+").allMatches(text)) {
    final word = m.group(0)!;
    final fix = _spelling[word.toLowerCase()];
    if (fix != null) add(m.start, word.length, 'spelling', 'error', 'Check the spelling of "$word".', fix);
    if (word == 'i' || word.startsWith("i'")) {
      add(m.start, 1, 'capitalisation', 'error', 'Write "I" with a capital letter.', 'I');
    }
  }
  for (final m in RegExp(r'\b(\w+) \1\b', caseSensitive: false).allMatches(text)) {
    add(m.start, m.end - m.start, 'grammar', 'error', 'The word "${m.group(1)}" is repeated.', m.group(1));
  }
  for (final m in RegExp(r'(^|[.!?]\s+)([a-z])').allMatches(text)) {
    final at = m.start + m.group(1)!.length;
    add(at, 1, 'capitalisation', 'error', 'Start a sentence with a capital letter.', m.group(2)!.toUpperCase());
  }
  for (final m in RegExp(r' {2,}').allMatches(text)) {
    add(m.start, m.end - m.start, 'punctuation', 'warning', 'Use one space between words.', ' ');
  }
  for (final m in RegExp(r' [,.!?]').allMatches(text)) {
    add(m.start, 2, 'punctuation', 'warning', 'No space before punctuation.', m.group(0)!.trim());
  }
  final trimmed = text.trimRight();
  if (trimmed.isNotEmpty && !RegExp(r'[.!?"\x27)]$').hasMatch(trimmed)) {
    add(trimmed.length - 1, 1, 'punctuation', 'warning', 'End your last sentence with a full stop.',
        '${trimmed[trimmed.length - 1]}.');
  }
  issues.sort((a, b) => a.offset.compareTo(b.offset));

  // Corrected text: apply every suggestion from the end, so earlier offsets stay right.
  var corrected = text;
  for (final i in issues.reversed) {
    if (i.suggestion == null) continue;
    corrected = corrected.replaceRange(i.offset, i.offset + i.length, i.suggestion!);
  }

  final words = RegExp(r"[A-Za-z']+").allMatches(text).map((m) => m.group(0)!).toList();
  final errors = issues.where((i) => i.isError).length;
  final warnings = issues.length - errors;
  final sentences = math.max(1, RegExp(r'[.!?]+').allMatches(text).length);
  final avgSentence = words.length / sentences;
  final longWords = words.where((w) => w.length >= 7).length / math.max(1, words.length);
  final errorRate = errors / math.max(1, words.length);

  // Level from length, sentence size, vocabulary and accuracy (a rough local estimate).
  var points = 0;
  if (words.length >= 40) points++;
  if (words.length >= 100) points++;
  if (avgSentence >= 10) points++;
  if (avgSentence >= 16) points++;
  if (longWords >= 0.15) points++;
  if (longWords >= 0.25) points++;
  if (errorRate > 0.08) points -= 2;
  const bands = ['A1', 'A2', 'B1', 'B2', 'C1'];
  final level = bands[(points * 4 ~/ 6).clamp(0, bands.length - 1)];

  final lengthBonus = math.min(10, words.length ~/ 10);
  final score = (90 + lengthBonus - errors * 8 - warnings * 3).clamp(20, 98);

  return WritingResult(
    wordCount: words.length,
    score: score,
    estimatedLevel: level,
    levelConfidence: words.length >= 50 ? 0.7 : 0.45,
    levelSource: 'demo',
    errorCount: errors,
    warningCount: warnings,
    correctedText: corrected,
    issues: issues,
  );
}
