import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theychat/main.dart';

void main() {
  testWidgets('Name is required before connecting to the shared conversation', (
    tester,
  ) async {
    await tester.pumpWidget(const CommentApp());
    expect(find.text('They Chat'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Join'));
    await tester.pump();
    expect(find.text('Please enter your name.'), findsOneWidget);
  });
}
