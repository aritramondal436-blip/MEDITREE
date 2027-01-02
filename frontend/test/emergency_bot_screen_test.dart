import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/screens/emergency_bot_screen.dart';
import 'package:emergency_app/services/api_service.dart';
import 'package:emergency_app/widgets/emergency_message_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _collectPlainText(WidgetTester tester) {
  final buffer = StringBuffer();
  for (final element in find.byType(RichText).evaluate()) {
    final widget = element.widget as RichText;
    buffer.write(widget.text.toPlainText());
    buffer.write('\n');
  }
  return buffer.toString();
}

void main() {
  group('Emergency markdown parsing', () {
    test('parses bold spans and strips stray * and # markers', () {
      final spans = parseFormattedSpans(
        '### Apply **cool water** *immediately* #not-raw',
        baseStyle: const TextStyle(fontWeight: FontWeight.w400),
      );

      final combined = spans.map((s) => s.text ?? '').join();
      expect(combined, isNot(contains('*')));
      expect(combined, isNot(contains('#')));
      expect(combined, contains('cool water'));

      final boldSpan = spans.firstWhere((s) => s.text == 'cool water');
      expect(boldSpan.style?.fontWeight, FontWeight.w700);
    });

    test('extracts numbered steps, bold titles, bullets, and escalation box', () {
      const sample = '''
### Burn First Aid
1. **Cool the burn:** Hold under cool running water for 10 to 20 minutes.
**2. Remove tight items:** Take off rings or watches before swelling starts.
**3.** **Cover loosely:** Use a clean, non-stick dressing.
**4. Avoid home remedies: Do not apply ice or butter.**
* Watch for blistering

If the burn is large or on the face, seek immediate medical attention or call 108/112.
''';

      final parsed = parseEmergencyMessage(sample);
      expect(parsed.escalationLines.length, 1);
      expect(parsed.escalationLines.first, contains('108/112'));

      final steps = parsed.bodyBlocks
          .where((b) => b.type == EmergencyBlockType.step)
          .toList();
      expect(steps.length, 4);

      expect(steps[0].stepNumber, '1');
      expect(steps[0].stepTitle, 'Cool the burn:');
      expect(steps[0].text, contains('Hold under cool running water'));

      expect(steps[1].stepNumber, '2');
      expect(steps[1].stepTitle, 'Remove tight items:');

      expect(steps[2].stepNumber, '3');
      expect(steps[2].stepTitle, 'Cover loosely:');

      expect(steps[3].stepNumber, '4');
      expect(steps[3].stepTitle, 'Avoid home remedies:');
      expect(steps[3].text, 'Do not apply ice or butter.');

      expect(
        parsed.bodyBlocks.any((b) => b.type == EmergencyBlockType.bullet),
        isTrue,
      );
    });

    test('handles greeting without escalation callout or action button', () {
      const greeting =
          "Hi, I'm MEDI-TREE's emergency assistant. Describe what happened, and I'll guide you step by step.";
      final parsed = parseEmergencyMessage(greeting, detectEscalation: false);
      expect(parsed.escalationLines, isEmpty);
      expect(hasEmergencyActionTrigger(greeting, isGreeting: true), isFalse);
      expect(hasEmergencyActionTrigger('Call 108 immediately'), isTrue);
      expect(hasEmergencyActionTrigger('Visit the nearest hospital'), isTrue);
      expect(hasEmergencyActionTrigger('Rest and drink water'), isFalse);
      expect(hasEmergencyActionTrigger('Call 1080 support'), isFalse);
    });
  });

  group('Emergency bot widgets', () {
    testWidgets('renders step badges, warning callout, and zero raw markdown',
        (tester) async {
      const reply = '''
Here are immediate steps:
1. **Cool the burn:** Run cool water over the area.
2. **Cover gently:** Use sterile gauze.
If symptoms worsen, call **108** or visit an emergency hospital.
''';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: EmergencyMessageContent(text: reply),
            ),
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

      final renderedText = _collectPlainText(tester);
      expect(renderedText, isNot(contains('*')));
      expect(renderedText, isNot(contains('#')));
      expect(renderedText, contains('Cool the burn:'));
      expect(renderedText, contains('call 108'));
    });

    testWidgets('chat screen shows disclaimer, divider, padding, and greeting',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const EmergencyBotScreen(),
        ),
      );

      expect(
        find.text(
          'First-aid guidance only. For life-threatening emergencies, call 108/112 immediately.',
        ),
        findsOneWidget,
      );
      expect(find.text('MediTree AI'), findsOneWidget);
      expect(find.text('Book Ambulance'), findsNothing);
      expect(find.byType(Divider), findsOneWidget);
      expect(find.byType(ClipRect), findsWidgets);

      final listViews = tester.widgetList<ListView>(find.byType(ListView));
      final chatList = listViews.firstWhere(
        (lv) => lv.scrollDirection == Axis.vertical,
      );
      expect(chatList.padding, const EdgeInsets.fromLTRB(16, 12, 16, 16));
      expect(find.byIcon(Icons.add_comment_outlined), findsOneWidget);
      expect(find.byIcon(Icons.history_rounded), findsOneWidget);
    });

    testWidgets('persists sessionId across sends and handles 429 cleanly', (
      tester,
    ) async {
      final sentCalls = <({String message, String? sessionId})>[];
      var callIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: EmergencyBotScreen(
            sendChat: (message, {sessionId}) async {
              sentCalls.add((message: message, sessionId: sessionId));
              callIndex++;
              if (callIndex == 1) {
                return const ChatSendResult(
                  sessionId: 'sess-101',
                  reply: '1. **Cool the burn:** Use cool running water.',
                );
              }
              if (callIndex == 2) {
                return const ChatSendResult(
                  sessionId: 'sess-101',
                  reply: 'Keep the area loosely covered.',
                );
              }
              throw const ApiException(
                'Too many requests. Please slow down.',
                statusCode: 429,
              );
            },
          ),
        ),
      );

      // 1st message starts a new session (sessionId == null).
      await tester.tap(find.text('Burn first aid'));
      await tester.pumpAndSettle();
      expect(sentCalls.last.sessionId, isNull);
      expect(find.text('1'), findsOneWidget);

      // 2nd message reuses the saved sessionId.
      await tester.enterText(find.byType(TextField), 'What next?');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      expect(sentCalls.last.sessionId, 'sess-101');
      expect(find.text('Keep the area loosely covered.'), findsOneWidget);

      // 3rd message returns 429 -> displays backend detail message.
      await tester.enterText(find.byType(TextField), 'Again');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text('Too many requests. Please slow down.'),
        findsOneWidget,
      );

      // New Chat resets sessionId back to null.
      await tester.tap(find.byIcon(Icons.add_comment_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Keep the area loosely covered.'), findsNothing);
    });

    testWidgets(
      'history sheet loads session, highlights active, deletes, and clears all',
      (tester) async {
        var sessions = <ChatSessionSummary>[
          ChatSessionSummary(
            id: 's1',
            title: 'Burn care',
            lastMessage: 'Cool under running water',
            updatedAt: DateTime.now().subtract(const Duration(minutes: 5)),
          ),
          ChatSessionSummary(
            id: 's2',
            title: 'Chest pain alert',
            lastMessage: 'Call 108 immediately',
            updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
          ),
        ];
        final deletedIds = <String>[];
        var clearedAll = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: EmergencyBotScreen(
              fetchSessions: () async => List.of(sessions),
              fetchSessionDetail: (id) async => ChatSessionDetail(
                id: id,
                title: 'Burn care',
                messages: const [
                  ChatHistoryMessage(role: 'user', text: 'I burned my hand'),
                  ChatHistoryMessage(
                    role: 'assistant',
                    text: '1. **Rinse:** Cool water for 10 mins.',
                  ),
                ],
              ),
              deleteSession: (id) async {
                deletedIds.add(id);
                sessions = sessions.where((s) => s.id != id).toList();
              },
              clearAllSessions: () async {
                clearedAll = true;
                sessions = [];
              },
            ),
          ),
        );

        // Open History sheet and tap first session.
        await tester.tap(find.byIcon(Icons.history_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Chat History'), findsOneWidget);
        expect(find.text('Burn care'), findsOneWidget);
        expect(find.text('Cool under running water'), findsOneWidget);
        expect(find.text('5m ago'), findsOneWidget);
        expect(find.text('Chest pain alert'), findsOneWidget);

        await tester.tap(find.text('Burn care'));
        await tester.pumpAndSettle();
        expect(find.text('I burned my hand'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(_collectPlainText(tester), contains('Rinse:'));

        // Re-open History and delete the active session -> resets chat.
        await tester.tap(find.byIcon(Icons.history_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
        await tester.pumpAndSettle();
        expect(deletedIds, ['s1']);
        expect(find.text('Burn care'), findsNothing);

        // Clear all with confirmation dialog -> shows empty state.
        await tester.tap(find.text('Clear all'));
        await tester.pumpAndSettle();
        expect(find.text('Clear all conversations?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Clear all'));
        await tester.pumpAndSettle();
        expect(clearedAll, isTrue);
        expect(find.text('No past conversations yet'), findsOneWidget);
      },
    );
  });
}
