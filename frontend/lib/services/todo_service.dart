import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/todo_model.dart';
import '../models/user_model.dart';

class ToDoService {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Future<dynamic> addUserProperty(
    ToDoModel toDoModel,
    UserModel userModel,
  ) async {
    try {
      var docId = firestore.collection('events').doc();
      ToDoModel toDoModelToAdd = ToDoModel(
        id: docId.id,
        usedId: userModel.id,
        title: toDoModel.title,
        description: toDoModel.description,
        latitude: toDoModel.latitude,
        longitude: toDoModel.longitude,
        isCompleted: false,
        isNotified: false,
        createdAt: DateTime.now().millisecondsSinceEpoch,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      await firestore
          .collection('todos')
          .doc(docId.id)
          .set(toDoModelToAdd.toJson())
          .whenComplete(() => null)
          .catchError((e) {
            throw e;
          });
      return toDoModelToAdd;
    } catch (e) {
      if (kDebugMode) {
        print("ERROR WHILE SAVING TODO DATA: ${e.toString()}");
      }
      return null;
    }
  }

  Future<dynamic> updateTodo(ToDoModel toDoModel) async {
    try {
      await firestore
          .collection('todos')
          .doc(toDoModel.id)
          .update(toDoModel.toJson())
          .whenComplete(() => null)
          .catchError((e) {
            throw e;
          });
      return toDoModel;
    } catch (e) {
      if (kDebugMode) {
        print("ERROR WHILE UPDATING TODO DATA: ${e.toString()}");
      }
      return null;
    }
  }

  Future<void> deleteTodo(String todoId) async {
    try {
      await FirebaseFirestore.instance.collection('todos').doc(todoId).delete();
    } catch (e) {
      if (kDebugMode) print("ERROR WHILE DELETING TODO: ${e.toString()}");
    }
  }

  Future<List<ToDoModel>> getAllTodo(String userId) async {
    List<ToDoModel> temp = [];
    await FirebaseFirestore.instance
        .collection("todos")
        .where("usedId", isEqualTo: userId)
        .get()
        .then((value) {
          for (var i in value.docs) {
            temp.add(ToDoModel.fromJson(i.data()));
          }
          temp.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
        });
    return temp;
  }
}
