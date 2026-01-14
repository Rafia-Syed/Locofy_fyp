class ToDoModel {
  String id;
  String? usedId;
  String? title;
  String? description;
  double? latitude;
  double? longitude;
  bool? isCompleted;
  bool? isNotified;
  int? createdAt;
  int? updatedAt;

  ToDoModel({
    required this.id,
    this.usedId,
    this.title,
    this.description,
    this.latitude,
    this.longitude,
    this.isCompleted,
    this.isNotified,
    this.createdAt,
    this.updatedAt,
  });

  factory ToDoModel.fromJson(Map<String, dynamic> json) {
    return ToDoModel(
      id: json['id'],
      usedId: json['usedId'],
      title: json['title'],
      description: json['description'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      isCompleted: json['isCompleted'],
      isNotified: json['isNotified'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usedId': usedId,
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'isCompleted': isCompleted,
      'isNotified': isNotified,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  ToDoModel copyWith({
    String? id,
    String? usedId,
    String? title,
    String? description,
    double? latitude,
    double? longitude,
    bool? isCompleted,
    bool? isNotified,
    int? createdAt,
    int? updatedAt,
  }) {
    return ToDoModel(
      id: id ?? this.id,
      usedId: usedId ?? this.usedId,
      title: title ?? this.title,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isCompleted: isCompleted ?? this.isCompleted,
      isNotified: isNotified ?? this.isNotified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
