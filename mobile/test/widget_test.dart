import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_tracker/data/models/task_model.dart';
import 'package:task_tracker/presentation/widgets/status_badge.dart';
import 'package:task_tracker/presentation/widgets/task_card.dart';

TaskModel _task({String status = 'pending'}) {
  final now = DateTime.parse('2025-06-01T10:00:00.000Z');
  return TaskModel(
    id: '1',
    title: 'Buy groceries',
    description: 'Milk, eggs, and bread',
    status: status,
    createdAt: now,
    updatedAt: now,
  );
}

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('StatusBadge', () {
    testWidgets('shows "Pending" for a pending task', (tester) async {
      await tester.pumpWidget(_wrap(const StatusBadge(status: 'pending')));
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('shows "Done" for a done task', (tester) async {
      await tester.pumpWidget(_wrap(const StatusBadge(status: 'done')));
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Pending'), findsNothing);
    });
  });

  group('TaskCard', () {
    testWidgets('renders title, description, and pending badge', (tester) async {
      await tester.pumpWidget(_wrap(
        TaskCard(task: _task(), onTap: () {}, onToggleStatus: () {}),
      ));

      expect(find.text('Buy groceries'), findsOneWidget);
      expect(find.text('Milk, eggs, and bread'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
    });

    testWidgets('shows a check icon when the task is done', (tester) async {
      await tester.pumpWidget(_wrap(
        TaskCard(task: _task(status: 'done'), onTap: () {}, onToggleStatus: () {}),
      ));

      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('tapping the card invokes onTap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(_wrap(
        TaskCard(
          task: _task(),
          onTap: () => tapped = true,
          onToggleStatus: () {},
        ),
      ));

      await tester.tap(find.text('Buy groceries'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('tapping the checkbox invokes onToggleStatus', (tester) async {
      var toggled = false;
      await tester.pumpWidget(_wrap(
        TaskCard(
          task: _task(status: 'done'),
          onTap: () {},
          onToggleStatus: () => toggled = true,
        ),
      ));

      // The check icon sits inside the toggle target.
      await tester.tap(find.byIcon(Icons.check));
      await tester.pump();
      expect(toggled, isTrue);
    });
  });
}
