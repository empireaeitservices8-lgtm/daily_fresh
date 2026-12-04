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
  });
}
