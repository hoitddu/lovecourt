import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/main.dart';

void main() {
  testWidgets('App renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: LoveCourtApp()));
    expect(find.text(AppStringsKo.homeTitle), findsOneWidget);
    expect(find.text(AppStringsKo.homeStartButton), findsOneWidget);
  });
}
