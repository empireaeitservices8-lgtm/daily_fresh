import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/models/task_model.dart';
import 'package:dayfresh_app/widgets/task_filter_bar.dart';

void main() {
  group('Common Task Filter Options Tests', () {
    final sampleTasks = [
      TaskItem(
        id: '1',
        title: 'Weekly Inventory Audit',
        time: '10:00 AM',
        priority: TaskPriority.high,
        status: TaskStatus.pending,
        description: 'Count SKUs',
        branch: 'DF-MAIN - DayFresh Main Store',
        department: 'Inventory',
        assignedTo: 'Aslam',
        createdDate: DateTime(2026, 12, 3, 9, 0),
        targetExecutionDate: DateTime(2026, 12, 3, 18, 0),
      ),
      TaskItem(
        id: '2',
        title: 'Chiller Temperature Check',
        time: '11:00 AM',
        priority: TaskPriority.medium,
        status: TaskStatus.completed,
        description: 'Log dairy chiller',
        branch: 'DF-NORTH - North Branch',
        department: 'Finance',
        assignedTo: 'Maria Santos',
        createdDate: DateTime(2026, 12, 2, 9, 0),
        targetExecutionDate: DateTime(2026, 12, 2, 18, 0),
      ),
      TaskItem(
        id: '3',
        title: 'Promo Endcap Setup',
        time: '02:00 PM',
        priority: TaskPriority.low,
        status: TaskStatus.overdue,
        description: 'Marketing setup',
        branch: 'DF-MAIN - DayFresh Main Store',
        department: 'Marketing',
        assignedTo: 'John Doe',
        createdDate: DateTime(2026, 12, 1, 9, 0),
        targetExecutionDate: DateTime(2026, 12, 1, 18, 0),
      ),
    ];

    test('Filters by Branch, Department, Date, Task, Employee, and Task Status', () {
      // 1. Branch
      expect(TaskFilterCriteria(branch: 'DF-NORTH').apply(sampleTasks).length, 1);

      // 2. Department
      expect(TaskFilterCriteria(department: 'Inventory').apply(sampleTasks).length, 1);

      // 3. Date
      expect(
        TaskFilterCriteria(date: DateTime(2026, 12, 3)).apply(sampleTasks).map((t) => t.id),
        ['1'],
      );

      // 4. Task
      expect(
        TaskFilterCriteria(taskQuery: 'Promo').apply(sampleTasks).map((t) => t.id),
        ['3'],
      );

      // 5. Employee
      expect(
        TaskFilterCriteria(employee: 'Maria').apply(sampleTasks).map((t) => t.id),
        ['2'],
      );

      // 6. Task Status (Pending / Completed / Overdue)
      expect(
        TaskFilterCriteria(status: 'Pending').apply(sampleTasks).map((t) => t.id),
        ['1'],
      );
      expect(
        TaskFilterCriteria(status: 'Completed').apply(sampleTasks).map((t) => t.id),
        ['2'],
      );
      expect(
        TaskFilterCriteria(status: 'Overdue').apply(sampleTasks).map((t) => t.id),
        ['3'],
      );
    });

    test('Supports All Dates, Today, Last 7 Days, Current Month, Last Month, and Custom Range', () {
      final now = DateTime(2026, 12, 4, 15, 0);
      final datedTasks = [
        TaskItem(
          id: 't-today',
          title: 'Today Task',
          time: '09:00 AM',
          priority: TaskPriority.high,
          description: 'Today',
          createdDate: DateTime(2026, 12, 4, 8, 0),
          targetExecutionDate: DateTime(2026, 12, 4, 17, 0),
        ),
        TaskItem(
          id: 't-week',
          title: '5 Days Ago Task',
          time: '09:00 AM',
          priority: TaskPriority.medium,
          description: 'Last 7 days',
          createdDate: DateTime(2026, 11, 29, 8, 0),
          targetExecutionDate: DateTime(2026, 11, 29, 17, 0),
        ),
        TaskItem(
          id: 't-prev-month',
          title: 'Mid Last Month Task',
          time: '09:00 AM',
          priority: TaskPriority.low,
          description: 'Last month',
          createdDate: DateTime(2026, 11, 10, 8, 0),
          targetExecutionDate: DateTime(2026, 11, 10, 17, 0),
        ),
        TaskItem(
          id: 't-curr-month-early',
          title: 'Dec 1 Task',
          time: '09:00 AM',
          priority: TaskPriority.low,
          description: 'Current month',
          createdDate: DateTime(2026, 12, 1, 8, 0),
          targetExecutionDate: DateTime(2026, 12, 1, 17, 0),
        ),
      ];

      // All Dates
      expect(
        TaskFilterCriteria(datePeriod: DateFilterPeriod.allDates)
            .apply(datedTasks, nowOverride: now)
            .length,
        4,
      );

      // Today
      expect(
        TaskFilterCriteria(datePeriod: DateFilterPeriod.today)
            .apply(datedTasks, nowOverride: now)
            .map((t) => t.id),
        ['t-today'],
      );

      // Last 7 Days (Nov 28 - Dec 4)
      expect(
        TaskFilterCriteria(datePeriod: DateFilterPeriod.last7Days)
            .apply(datedTasks, nowOverride: now)
            .map((t) => t.id),
        ['t-today', 't-week', 't-curr-month-early'],
      );

      // Current Month (Dec 1 - Dec 31)
      expect(
        TaskFilterCriteria(datePeriod: DateFilterPeriod.currentMonth)
            .apply(datedTasks, nowOverride: now)
            .map((t) => t.id),
        ['t-today', 't-curr-month-early'],
      );

      // Last Month (Nov 1 - Nov 30)
      expect(
        TaskFilterCriteria(datePeriod: DateFilterPeriod.lastMonth)
            .apply(datedTasks, nowOverride: now)
            .map((t) => t.id),
        ['t-week', 't-prev-month'],
      );

      // Custom Range (Nov 25 - Dec 2)
      expect(
        TaskFilterCriteria(
          datePeriod: DateFilterPeriod.customRange,
          fromDate: DateTime(2026, 11, 25),
          toDate: DateTime(2026, 12, 2),
        ).apply(datedTasks, nowOverride: now).map((t) => t.id),
        ['t-week', 't-curr-month-early'],
      );
    });

    testWidgets('Tapping Date pill opens all 6 Date Filter options and Custom Range pickers',
        (WidgetTester tester) async {
      final criteria = TaskFilterCriteria();
      final controller = TextEditingController();
      int changedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommonTaskFilterBar(
              criteria: criteria,
              taskSearchController: controller,
              branches: const ['Branch 1'],
              departments: const ['Inventory'],
              employees: const ['Staff 1'],
              onChanged: () => changedCount++,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Date'));
      await tester.pumpAndSettle();

      expect(find.text('Date Filter (Period)'), findsOneWidget);
      expect(find.text('All Dates'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Last 7 Days'), findsOneWidget);
      expect(find.text('Current Month'), findsOneWidget);
      expect(find.text('Last Month'), findsOneWidget);
      expect(find.text('Custom Range'), findsOneWidget);

      await tester.tap(find.text('Custom Range'));
      await tester.pumpAndSettle();

      expect(find.text('FROM DATE'), findsOneWidget);
      expect(find.text('TO DATE'), findsOneWidget);
      expect(find.text('Apply Date Range'), findsOneWidget);

      await tester.tap(find.text('Last 7 Days'));
      await tester.pumpAndSettle();

      expect(criteria.datePeriod, DateFilterPeriod.last7Days);
      expect(changedCount, 1);
    });
  });
}
