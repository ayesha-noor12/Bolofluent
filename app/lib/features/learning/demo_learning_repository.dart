import '../../core/api_client.dart';
import '../../core/constants/skills.dart';
import '../../core/demo_store.dart';
import 'learning_models.dart';
import 'learning_repository.dart';

/// In-app copy of the backend rules, so the app works without the server.
/// Same rules as Step 15: lessons in order, next levels locked, quiz unlocks after ALL lessons.
/// Finishing a lesson adds XP, keeps the streak and logs activity in the shared [DemoStore].
class DemoLearningRepository implements LearningRepository {
  /// Pass the app's shared store; tests get their own fresh one.
  DemoLearningRepository({DemoStore? store}) : store = store ?? DemoStore();

  final DemoStore store;

  static const int lessonXp = 15;

  /// The band placement set, or A1 (the start of the road).
  String get _band => store.placementBand ?? 'A1';

  static const List<String> _levelTitles = [
    'Me and my family', 'Food and home', 'Daily life', 'Places', 'Free time',
  ];

  int _currentPosition = 1;          // which level of the band I'm on
  int _levelNumber = 1;              // my personal counter
  final Set<int> _done = {};         // completed lesson ids

  static Map<String, String> _word(String word, String meaning, String example) =>
      {'word': word, 'meaning': meaning, 'example': example};

  // level position → its lessons (ids 101.. for level 1, 201.. for level 2)
  final Map<int, List<LessonDetail>> _lessons = {
    1: [
      LessonDetail(lessonId: 101, title: 'Family words', lessonType: 'vocabulary', position: 1,
          completed: false, content: {'words': [
            _word('mother', 'your female parent', 'My mother is a teacher.'),
            _word('brother', 'a boy with the same parents as you', 'I have one brother.'),
            _word('grandfather', 'the father of your mother or father', 'My grandfather is 70.'),
          ]}),
      LessonDetail(lessonId: 102, title: 'Describing people', lessonType: 'vocabulary', position: 2,
          completed: false, content: {'words': [
            _word('tall', 'higher than most people', 'My father is tall.'),
            _word('kind', 'nice and caring to others', 'My sister is very kind.'),
            _word('young', 'not old', 'My cousin is young.'),
          ]}),
      LessonDetail(lessonId: 103, title: "Verb 'to be'", lessonType: 'grammar', position: 3,
          completed: false, content: {
            'explanation': 'Use am with I, is with he/she/it, and are with you/we/they.',
            'examples': ['I am a student.', 'She is happy.', 'They are at home.'],
          }),
    ],
    2: [
      LessonDetail(lessonId: 201, title: 'Food and drink', lessonType: 'vocabulary', position: 1,
          completed: false, content: {'words': [
            _word('bread', 'a food made from flour and baked', 'I eat bread for breakfast.'),
            _word('water', 'the clear drink from rain and rivers', 'Please give me some water.'),
            _word('rice', 'small white grains you cook', 'We eat rice every day.'),
          ]}),
      LessonDetail(lessonId: 202, title: 'There is / there are', lessonType: 'grammar', position: 2,
          completed: false, content: {
            'explanation': "Use 'there is' for one thing and 'there are' for many things.",
            'examples': ['There is a cat in the garden.', 'There are two chairs in the room.'],
          }),
      LessonDetail(lessonId: 203, title: 'In the kitchen', lessonType: 'vocabulary', position: 3,
          completed: false, content: {'words': [
            _word('cup', 'a small bowl with a handle for drinks', 'I drink tea from a cup.'),
            _word('table', 'furniture with a flat top and legs', 'The food is on the table.'),
            _word('cook', 'to make food hot and ready to eat', 'My father likes to cook.'),
          ]}),
    ],
    3: [
      LessonDetail(lessonId: 301, title: 'My day', lessonType: 'vocabulary', position: 1,
          completed: false, content: {'words': [
            _word('wake up', 'to stop sleeping', 'I wake up at seven.'),
            _word('breakfast', 'the first meal of the day', 'We have breakfast together.'),
            _word('work', 'the job you do', 'She goes to work by bus.'),
          ]}),
      LessonDetail(lessonId: 302, title: 'Present simple', lessonType: 'grammar', position: 2,
          completed: false, content: {
            'explanation': 'Use do with I/you/we/they and does with he/she/it for questions.',
            'examples': ['Do you like tea?', 'Does she work here?', 'They do their homework.'],
          }),
      LessonDetail(lessonId: 303, title: 'Telling the time', lessonType: 'vocabulary', position: 3,
          completed: false, content: {'words': [
            _word('morning', 'the early part of the day', 'I study in the morning.'),
            _word('evening', 'the end of the day before night', 'We watch TV in the evening.'),
            _word('late', 'after the usual time', 'Sorry, I am late.'),
          ]}),
    ],
    4: [
      LessonDetail(lessonId: 401, title: 'Around town', lessonType: 'vocabulary', position: 1,
          completed: false, content: {'words': [
            _word('station', 'a place where trains stop', 'The station is near my house.'),
            _word('market', 'a place where people buy and sell food', 'I buy fruit at the market.'),
            _word('hospital', 'a place where doctors help sick people', 'My aunt works at a hospital.'),
          ]}),
      LessonDetail(lessonId: 402, title: 'In, on, at', lessonType: 'grammar', position: 2,
          completed: false, content: {
            'explanation': 'Use at for a point, on for a surface or a day, and in for inside a place or a month.',
            'examples': ['I am at the station.', 'The book is on the table.', 'We live in Lahore.'],
          }),
      LessonDetail(lessonId: 403, title: 'A or an', lessonType: 'grammar', position: 3,
          completed: false, content: {
            'explanation': 'Use an before a vowel sound and a before other sounds.',
            'examples': ['She is an engineer.', 'I have a car.', 'It is an old house.'],
          }),
    ],
    5: [
      LessonDetail(lessonId: 501, title: 'Hobbies', lessonType: 'vocabulary', position: 1,
          completed: false, content: {'words': [
            _word('read', 'to look at words and understand them', 'I read before bed.'),
            _word('swim', 'to move through water', 'We swim in summer.'),
            _word('paint', 'to make a picture with colours', 'My sister likes to paint.'),
          ]}),
      LessonDetail(lessonId: 502, title: 'Was and were', lessonType: 'grammar', position: 2,
          completed: false, content: {
            'explanation': 'Use was with I/he/she/it and were with you/we/they to talk about the past.',
            'examples': ['I was at home yesterday.', 'They were happy.', 'She was tired last night.'],
          }),
      LessonDetail(lessonId: 503, title: 'Weekend plans', lessonType: 'vocabulary', position: 3,
          completed: false, content: {'words': [
            _word('weekend', 'Saturday and Sunday', 'What do you do at the weekend?'),
            _word('visit', 'to go and see someone', 'We visit my grandmother on Sunday.'),
            _word('relax', 'to rest and feel calm', 'I relax in the park.'),
          ]}),
    ],
  };

  int _levelOfLesson(int lessonId) => lessonId ~/ 100;     // 101 → level 1, 202 → level 2

  List<LessonSummary> _summaries(int position) => (_lessons[position] ?? [])
      .map((l) => LessonSummary(lessonId: l.lessonId, title: l.title, lessonType: l.lessonType,
          position: l.position, completed: _done.contains(l.lessonId)))
      .toList();

  LevelProgress _progress(int position) {
    final lessons = _summaries(position);
    final done = lessons.where((lesson) => lesson.completed).length;
    return LevelProgress(completedCount: done, totalCount: lessons.length,
        quizUnlocked: lessons.isNotEmpty && done == lessons.length);
  }

  @override
  Future<CurrentLevel> currentLevel() async {
    final progress = _progress(_currentPosition);
    return CurrentLevel(
      levelNumber: _levelNumber,
      cefrBand: _band,
      levelTitle: _levelTitles[_currentPosition - 1],
      bandPosition: _currentPosition,
      levelsInBand: _levelTitles.length,
      checkpointNext: _currentPosition == _levelTitles.length,
      lessons: _summaries(_currentPosition),
      completedCount: progress.completedCount,
      totalCount: progress.totalCount,
      quizUnlocked: progress.quizUnlocked,
    );
  }

  @override
  Future<LearningPath> path() async => LearningPath(
        cefrBand: _band,
        levels: [
          for (var position = 1; position <= _levelTitles.length; position++)
            PathLevel(
              levelNumber: _levelNumber + (position - _currentPosition),
              bandPosition: position,
              title: _levelTitles[position - 1],
              status: position < _currentPosition
                  ? 'done'
                  : position == _currentPosition
                      ? 'current'
                      : 'locked',
            ),
        ],
      );

  @override
  Future<LessonDetail> lesson(int lessonId) async {
    final position = _levelOfLesson(lessonId);
    final found = (_lessons[position] ?? []).where((l) => l.lessonId == lessonId);
    if (found.isEmpty) throw ApiException('Lesson not found.');
    if (position > _currentPosition) throw ApiException('Finish your current level first.');
    return found.first.copyWith(completed: _done.contains(lessonId));
  }

  @override
  Future<LevelProgress> completeLesson(int lessonId) async {
    final detail = await lesson(lessonId);  // same checks: exists + not locked
    if (_done.add(lessonId)) {              // a Set → adding twice still counts once
      store.lessonsDone++;
      final words = detail.words.length;
      store.record(
        title: 'Lesson: ${detail.title}',
        detail: detail.isGrammar ? 'Lesson complete' : '$words new ${words == 1 ? 'word' : 'words'}',
        skill: detail.isGrammar ? Skill.grammar : Skill.vocabulary,
        xp: lessonXp,
        minutes: 4,
      );
    }
    return _progress(_levelOfLesson(lessonId));
  }

  /// Used by the demo quiz (18B) when a level quiz is passed.
  void moveToNextLevel() {
    if (_currentPosition < _levelTitles.length) {
      _currentPosition++;
      _levelNumber++;
      store.touch();                        // Home and the journey map show the new level
    }
  }
}