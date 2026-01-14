class TaskHistoryModel {
  String id;
  String? usedId;
  String? todoId;
  String? title;
  String? description;
  double? latitude;
  double? longitude;
  bool? isCompleted;
  bool? isNotified;
  bool? aiReminderSent; // Track if AI reminder has been sent for deleted todo
  int? createdAt;
  int? updatedAt;

  TaskHistoryModel({
    required this.id,
    this.todoId,
    this.usedId,
    this.title,
    this.description,
    this.latitude,
    this.longitude,
    this.isCompleted,
    this.isNotified,
    this.aiReminderSent,
    this.createdAt,
    this.updatedAt,
  });

  factory TaskHistoryModel.fromJson(Map<String, dynamic> json) {
    return TaskHistoryModel(
      id: json['id'],
      todoId: json['todoId'],
      usedId: json['usedId'],
      title: json['title'],
      description: json['description'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      isCompleted: json['isCompleted'],
      isNotified: json['isNotified'],
      aiReminderSent: json['aiReminderSent'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'todoId': todoId,
      'usedId': usedId,
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'isCompleted': isCompleted,
      'isNotified': isNotified,
      'aiReminderSent': aiReminderSent,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  TaskHistoryModel copyWith({
    String? id,
    String? todoId,
    String? usedId,
    String? title,
    String? description,
    double? latitude,
    double? longitude,
    bool? isCompleted,
    bool? isNotified,
    bool? aiReminderSent,
    int? createdAt,
    int? updatedAt,
  }) {
    return TaskHistoryModel(
      id: id ?? this.id,
      todoId: todoId ?? this.todoId,
      usedId: usedId ?? this.usedId,
      title: title ?? this.title,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isCompleted: isCompleted ?? this.isCompleted,
      isNotified: isNotified ?? this.isNotified,
      aiReminderSent: aiReminderSent ?? this.aiReminderSent,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
