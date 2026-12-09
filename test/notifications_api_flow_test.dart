import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dayfresh_app/api_endpoints/api_endpoints.dart';
import 'package:dayfresh_app/models/user_model.dart';
import 'package:dayfresh_app/providers/app_state.dart';
import 'package:dayfresh_app/repositories/gm_repository.dart';
import 'package:dayfresh_app/screens/notifications_screen.dart';
import 'package:dayfresh_app/services/staff_api_service.dart';

class _TrackingGmNotificationRepo extends GmRepository {
  final List<String?> fetchedCategories = [];
  Completer<List<Map<String, dynamic>>>? pendingCompleter;

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({
    String? category,
  }) async {
    fetchedCategories.add(category);
    if (pendingCompleter != null && category == 'tasks') {
      return await pendingCompleter!.future;
    }
    if (category == 'tasks') {
      return [
        {
          'id': 10,
          'title': 'Task Assigned',
          'message': 'Audit inventory',
          'category': 'tasks',
          'is_read': false,
        },
      ];
    }
    if (category == 'checklists') {
      return [
        {
          'id': 20,
          'title': 'Daily Checklist Pending',
          'message': 'Complete morning SOP',
          'category': 'checklists',
          'is_read': false,
        },
      ];
    }
    if (category == 'arrears') {
      return [
        {
          'id': 30,
          'title': 'Arrears Alert',
          'message': 'Cutoff passed',
          'category': 'arrears',
          'is_read': false,
        },
      ];
    }
    return [
      {'id': 1, 'title': 'All Item', 'message': 'General alert', 'is_read': false},
    ];
  }
}

class _TrackingStaffNotificationApi implements StaffApiService {
  final List<String?> fetchedCategories = [];

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications({
    String? category,
  }) async {
    fetchedCategories.add(category);
    return [
      {
        'id': 99,
        'title': 'Staff Notification (${category ?? 'all'})',
        'message': 'Message',
        'category': category ?? 'tasks',
        'is_read': false,
      },
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('Notifications Category API Flow Tests', () {
    test('Endpoint builder formats all 4 category notification URLs correctly',
        () {
      expect(APIEndPoints.notificationsFiltered(), '/notifications/');
      expect(
          APIEndPoints.notificationsFiltered(category: 'all'), '/notifications/');
      expect(
        APIEndPoints.notificationsFiltered(category: 'tasks'),
        '/notifications/?category=tasks',
      );
      expect(
        APIEndPoints.notificationsFiltered(category: 'arrears'),
        '/notifications/?category=arrears',
      );
      expect(
        APIEndPoints.notificationsFiltered(category: 'checklists'),
        '/notifications/?category=checklists',
      );
    });

    testWidgets(
        'NotificationsScreen calls GET /notifications/ and ?category=tasks/checklists/arrears per tab',
        (WidgetTester tester) async {
      final repo = _TrackingGmNotificationRepo();
      final state = AppState(gmRepository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: NotificationsScreen(state: state),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.fetchedCategories, [null]);
      expect(find.text('All Item'), findsOneWidget);

      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      expect(repo.fetchedCategories, [null, 'tasks']);
      expect(find.text('Task Assigned'), findsOneWidget);

      await tester.tap(find.text('Checklists'));
      await tester.pumpAndSettle();
      expect(repo.fetchedCategories, [null, 'tasks', 'checklists']);
      expect(find.text('Daily Checklist Pending'), findsOneWidget);

      await tester.tap(find.text('Arrears'));
      await tester.pumpAndSettle();
      expect(repo.fetchedCategories, [null, 'tasks', 'checklists', 'arrears']);
      expect(find.text('Arrears Alert'), findsOneWidget);
    });

    testWidgets(
        'Switching to next tab shows centered loader while next notification API is in flight',
        (WidgetTester tester) async {
      final repo = _TrackingGmNotificationRepo();
      final state = AppState(gmRepository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: NotificationsScreen(state: state),
        ),
      );
      await tester.pumpAndSettle();

      // Simulate in-flight request when switching to Tasks tab
      repo.pendingCompleter = Completer<List<Map<String, dynamic>>>();
      await tester.tap(find.text('Tasks'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repo.pendingCompleter!.complete([
        {
          'id': 10,
          'title': 'Task Assigned',
          'message': 'Audit inventory',
          'category': 'tasks',
          'is_read': false,
        },
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Task Assigned'), findsOneWidget);
    });

    test('Authenticated Staff user fetches category notifications via StaffApiService',
        () async {
      final staffApi = _TrackingStaffNotificationApi();
      final state = AppState(apiService: staffApi);
      await state.proceedWithAuthenticatedUser(UserModel.defaultStaff);
      staffApi.fetchedCategories.clear();

      await state.loadGmNotifications();
      await state.loadGmNotifications(category: 'tasks');
      await state.loadGmNotifications(category: 'checklists');
      await state.loadGmNotifications(category: 'arrears');

      expect(staffApi.fetchedCategories, [null, 'tasks', 'checklists', 'arrears']);
    });
  });
}
