class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.phoneNumber,
  });

  final String uid;
  final String name;
  final String email;

  /// Null for users who signed up with Google.
  final String? phoneNumber;

  /// Uses the field names of the Django API.
  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'first_name': name,
      'email': email,
      'phone_number': phoneNumber,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['id'].toString(),
      name: map['first_name'] as String,
      email: map['email'] as String,
      phoneNumber: map['phone_number'] as String?,
    );
  }
}
