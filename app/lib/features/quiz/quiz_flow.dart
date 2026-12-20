import 'package:flutter/widgets.dart';

import '../../core/navigation/bf_routes.dart';
import 'quiz_models.dart';
import 'quiz_repository.dart';
import 'quiz_result_screen.dart';
import 'quiz_screen.dart';

/// Quiz types sent to the quiz API.
class QuizTypes {
  QuizTypes._();
  static const String level = 'level_end';
  static const String checkpoint = 'checkpoint';
}

/// Opens the (unchanged, anti-cheat) QuizScreen full screen, then the result.
/// The result screen itself offers the checkpoint and the band-up celebration.
Future<void> runQuizFlow(BuildContext context, {String quizType = QuizTypes.level, QuizRepository? repository}) async {
  final result = await BfRoutes.pushFullScreen<QuizResult>(
      context, QuizScreen(quizType: quizType, repository: repository));
  if (!context.mounted || result == null) return;     // null = the quiz ended early or was left
  await BfRoutes.fadeTo<void>(context, QuizResultScreen(result: result, quizType: quizType));
}
