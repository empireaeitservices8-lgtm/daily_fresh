import 'dart:async';
import 'package:flutter/foundation.dart';

enum OfflineItemType {
  randomTask,
  dailyChecklist,
  sectionArrangement,
  sectionRegister,
}

enum SyncItemStatus {
  pendingSync,
  synced,
  failed,
}

class QueuedSubmission {
  final String id;
  final OfflineItemType type;
  final String title;
  final String submitter;
  final DateTime queuedAt;
  final Map<String, dynamic> payload;
  SyncItemStatus status;
  String? errorMessage;
  int retryCount;

  QueuedSubmission({
    required this.id,
    required this.type,
    required this.title,
    required this.submitter,
    required this.queuedAt,
    required this.payload,
    this.status = SyncItemStatus.pendingSync,
    this.errorMessage,
    this.retryCount = 0,
  });

  String get typeLabel {
    switch (type) {
      case OfflineItemType.randomTask:
        return 'Task Submission';
      case OfflineItemType.dailyChecklist:
        return 'Daily Checklist';
      case OfflineItemType.sectionArrangement:
        return 'Section Arrangement';
      case OfflineItemType.sectionRegister:
        return 'Section Register';
    }
  }
}

typedef SubmissionSyncStatus = SyncItemStatus;

class OfflineSyncService extends ChangeNotifier {
  static final OfflineSyncService _instance = OfflineSyncService._internal();
  factory OfflineSyncService() => _instance;
  OfflineSyncService._internal();

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  final List<QueuedSubmission> _queue = [];
  List<QueuedSubmission> get queue => List.unmodifiable(_queue);

  int get pendingCount =>
      _queue.where((item) => item.status == SyncItemStatus.pendingSync).length;

  int get syncedCount =>
      _queue.where((item) => item.status == SyncItemStatus.synced).length;

  int get failedCount =>
      _queue.where((item) => item.status == SyncItemStatus.failed).length;

  void setConnectivity(bool online) {
    if (_isOnline != online) {
      _isOnline = online;
      notifyListeners();
      if (_isOnline && pendingCount > 0) {
        syncPendingItems();
      }
    }
  }

  void toggleConnectivityForDemo() {
    setConnectivity(!_isOnline);
  }

  void toggleOnline() {
    toggleConnectivityForDemo();
  }

  void enqueueSubmission({
    required OfflineItemType type,
    required String title,
    required String submitter,
    required Map<String, dynamic> payload,
  }) {
    final item = QueuedSubmission(
      id: 'offline-${DateTime.now().millisecondsSinceEpoch}',
      type: type,
      title: title,
      submitter: submitter,
      queuedAt: DateTime.now(),
      payload: payload,
      status: _isOnline ? SyncItemStatus.synced : SyncItemStatus.pendingSync,
    );

    _queue.insert(0, item);
    notifyListeners();
  }

  Future<void> syncPendingItems() async {
    if (_isSyncing || !_isOnline) return;

    _isSyncing = true;
    notifyListeners();

    try {
      for (final item in _queue) {
        if (item.status == SyncItemStatus.pendingSync ||
            item.status == SyncItemStatus.failed) {
          await Future.delayed(const Duration(milliseconds: 300));
          item.retryCount++;
          item.status = SyncItemStatus.synced;
          item.errorMessage = null;
        }
      }
    } catch (e) {
      for (final item in _queue) {
        if (item.status == SyncItemStatus.pendingSync) {
          item.status = SyncItemStatus.failed;
          item.errorMessage = 'Network timeout: $e';
        }
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  void clearSynced() {
    _queue.removeWhere((item) => item.status == SyncItemStatus.synced);
    notifyListeners();
  }
}
