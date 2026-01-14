import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/task_history_model.dart';
import '../models/todo_model.dart';
import '../models/user_model.dart';

class TaskHistoryService {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Future<dynamic> addTaskHistory(
    ToDoModel toDoModel,
    UserModel userModel,
  ) async {
    try {
      var docId = firestore.collection('task_history').doc();
      TaskHistoryModel taskHistoryModelToAdd = TaskHistoryModel(
        id: docId.id,
        todoId: toDoModel.id,
        usedId: userModel.id,
        title: toDoModel.title,
        description: toDoModel.description,
        latitude: toDoModel.latitude,
        longitude: toDoModel.longitude,
        isCompleted: false,
        isNotified: false,
        aiReminderSent: false,
        createdAt: DateTime.now().millisecondsSinceEpoch,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      await firestore
          .collection('task_history')
          .doc(docId.id)
          .set(taskHistoryModelToAdd.toJson())
          .whenComplete(() => null)
          .catchError((e) {
            throw e;
          });
      return taskHistoryModelToAdd;
    } catch (e) {
      if (kDebugMode) {
        print("ERROR WHILE SAVING TASK HISTORY: ${e.toString()}");
      }
      return null;
    }
  }

  Future<List<TaskHistoryModel>> getTaskHistoryByUserId(String userId) async {
    List<TaskHistoryModel> temp = [];
    try {
      await firestore
          .collection('task_history')
          .where('usedId', isEqualTo: userId)
          .get()
          .then((value) {
            for (var doc in value.docs) {
              temp.add(TaskHistoryModel.fromJson(doc.data()));
            }
            temp.sort((a, b) => (b.createdAt ?? 0).compareTo(a.createdAt ?? 0));
          });
    } catch (e) {
      if (kDebugMode) {
        print("ERROR WHILE FETCHING TASK HISTORY: ${e.toString()}");
      }
    }
    return temp;
  }

  Future<void> markAIReminderSent(String taskHistoryId) async {
    try {
      await firestore.collection('task_history').doc(taskHistoryId).update({
        'aiReminderSent': true,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      if (kDebugMode) {
        print("ERROR WHILE UPDATING AI REMINDER STATUS: ${e.toString()}");
      }
    }
  }
}
