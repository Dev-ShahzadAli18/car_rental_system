class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phoneNumber,
    
  });

  final String uid;
  final String name;
  final String email;
  final String phoneNumber;

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String,
      name: map['name'] as String,
      email: map['email'] as String,
      phoneNumber: map['phoneNumber'] as String,
    );
  }
}
