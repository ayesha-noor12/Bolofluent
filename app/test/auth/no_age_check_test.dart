import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/auth/data/auth_route.dart';
import 'package:app/features/auth/screens/register_screen.dart';
import 'package:app/features/auth/widgets/adult_confirm_row.dart' show TermsConfirmRow;
import 'package:app/features/auth/widgets/auth_kit.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

Finder submit() => find.byType(AuthPillButton);

void main() {
  setUp(calmMotion);

  testWidgets('Sign up has no "18" checkbox or wording', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(RegisterScreen(auth: FakeAuth())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('18'), findsNothing);
  });

  test('AuthRoute has no age-check step', () {
    expect(AuthRoute.values.map((v) => v.name), isNot(contains('ageCheck')));
  });

  testWidgets('Create account is enabled with the Terms checkbox alone', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(RegisterScreen(auth: FakeAuth())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.widget<AuthPillButton>(submit()).onPressed, isNull);

    await tester.ensureVisible(find.text(TermsConfirmRow.label).last);
    await tester.tap(find.text(TermsConfirmRow.label).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.widget<AuthPillButton>(submit()).onPressed, isNotNull);
  });
}
