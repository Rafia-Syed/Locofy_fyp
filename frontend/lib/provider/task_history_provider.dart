import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../models/task_history_model.dart';
import '../services/task_history_service.dart';

class TaskHistoryProvider extends ChangeNotifier {
  final TaskHistoryService _taskHistoryService = TaskHistoryService();

  List<TaskHistoryModel> _taskHistory = [];
  bool _isLoading = false;
  String? _error;

  List<TaskHistoryModel> get taskHistory => _taskHistory;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchTaskHistory(String userId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final history = await _taskHistoryService.getTaskHistoryByUserId(userId);
      _taskHistory = history;
      _error = null;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) {
        print("Error fetching task history: $e");
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get task history entries that don't have matching todos and haven't been notified yet
  List<TaskHistoryModel> getDeletedTodos(List<String> currentTodoIds) {
    return _taskHistory.where((history) {
      // Check if todoId exists and is not in current todos
      if (history.todoId == null || currentTodoIds.contains(history.todoId)) {
        return false;
      }
      // Check if AI reminder has been sent (null or false means not sent yet)
      // For existing records without this field, null means not sent
      return history.aiReminderSent != true;
    }).toList();
  }

  // Mark a deleted todo as notified in Firebase to prevent duplicate notifications
  Future<void> markDeletedTodoAsNotified(String taskHistoryId) async {
    await _taskHistoryService.markAIReminderSent(taskHistoryId);
    // Refresh task history to update local state
    // Find the task history entry and update it locally
    final index = _taskHistory.indexWhere((h) => h.id == taskHistoryId);
    if (index != -1) {
      _taskHistory[index] = _taskHistory[index].copyWith(
        aiReminderSent: true,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      notifyListeners();
    }
  }
}
