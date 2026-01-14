class UserModel {
  String id;
  String userName;
  String email;
  String? profilePicture;
  String? address;
  String? phoneNumber;
  String? dateOfBirth;

  String? deviceToken;

  bool? isAdmin;
  int? createdAt;
  int? updatedAt;
  double? latitude;
  double? longitude;
  bool? isAIAssistantEnabled;

  UserModel({
    required this.id,
    required this.userName,
    required this.email,
    this.profilePicture,
    this.address,
    this.phoneNumber,
    this.dateOfBirth,
    this.deviceToken,
    this.isAdmin,
    this.createdAt,
    this.updatedAt,
    this.latitude,
    this.longitude,
    this.isAIAssistantEnabled,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      email: json['email'],
      userName: json['userName'],
      profilePicture: json['profilePicture'],
      address: json['address'],
      phoneNumber: json['phoneNumber'],
      dateOfBirth: json['dateOfBirth'],
      deviceToken: json['deviceToken'],
      isAdmin: json['isAdmin'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      isAIAssistantEnabled: json['isAIAssistantEnabled'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'userName': userName,
      'profilePicture': profilePicture,
      'address': address,
      'phoneNumber': phoneNumber,
      'dateOfBirth': dateOfBirth,
      'latitude': latitude,
      'longitude': longitude,
      'deviceToken': deviceToken,
      'isAdmin': isAdmin,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'isAIAssistantEnabled': isAIAssistantEnabled,
    };
  }

  UserModel copyWith({
    String? id,
    String? userName,
    String? email,
    String? profilePicture,
    String? address,
    String? phoneNumber,
    String? dateOfBirth,
    List<dynamic>? favoriteProperty,
    String? deviceToken,
    bool? isAdmin,
    int? createdAt,
    int? updatedAt,
    double? latitude,
    double? longitude,
    bool? isAIAssistantEnabled,
  }) {
    return UserModel(
      id: id ?? this.id,
      userName: userName ?? this.userName,
      email: email ?? this.email,
      profilePicture: profilePicture ?? this.profilePicture,
      address: address ?? this.address,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      deviceToken: deviceToken ?? this.deviceToken,
      isAdmin: isAdmin ?? this.isAdmin,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isAIAssistantEnabled: isAIAssistantEnabled ?? this.isAIAssistantEnabled,
    );
  }
}
