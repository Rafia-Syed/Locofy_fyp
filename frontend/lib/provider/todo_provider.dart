import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../models/todo_model.dart';
import '../models/user_model.dart';
import '../services/todo_service.dart';
import '../services/task_history_service.dart';

class TodoProvider extends ChangeNotifier {
  final ToDoService _todoService = ToDoService();
  final TaskHistoryService _taskHistoryService = TaskHistoryService();

  List<ToDoModel> _todos = [];
  bool _isLoading = false;
  String? _error;

  List<ToDoModel> get todos => _todos;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Get completed todos
  List<ToDoModel> get completedTodos {
    return _todos.where((todo) => todo.isCompleted == true).toList();
  }

  // Get pending todos
  List<ToDoModel> get pendingTodos {
    return _todos.where((todo) => todo.isCompleted != true).toList();
  }

  Future<void> fetchTodos(String userId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final todos = await _todoService.getAllTodo(userId);
      _todos = todos;
      _error = null;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) {
        print("Error fetching todos: $e");
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addTodo(ToDoModel todo, UserModel userModel) async {
    try {
      final result = await _todoService.addUserProperty(todo, userModel);
      if (result != null) {
        // Add to task history only if AI powered reminders is enabled
        if (userModel.isAIAssistantEnabled == true) {
          await _taskHistoryService.addTaskHistory(result, userModel);
        }
        await fetchTodos(userModel.id);
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print("Error adding todo: $e");
      }
      return false;
    }
  }

  Future<bool> updateTodo(ToDoModel todo, String userId) async {
    try {
      final result = await _todoService.updateTodo(todo);
      if (result != null) {
        await fetchTodos(userId);
        return true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print("Error updating todo: $e");
      }
      return false;
    }
  }

  Future<bool> deleteTodo(
    String todoId,
    String userId,
    UserModel? userModel,
  ) async {
    try {
      await _todoService.deleteTodo(todoId);
      await fetchTodos(userId);
      return true;
    } catch (e) {
      if (kDebugMode) {
        print("Error deleting todo: $e");
      }
      return false;
    }
  }

  Future<bool> toggleTodoCompletion(ToDoModel todo, String userId) async {
    try {
      final updatedTodo = todo.copyWith(
        isCompleted: !(todo.isCompleted ?? false),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      return await updateTodo(updatedTodo, userId);
    } catch (e) {
      if (kDebugMode) {
        print("Error toggling todo completion: $e");
      }
      return false;
    }
  }
}
