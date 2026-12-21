enum UserRole {
  attendee('attendee', 'Attendee'),
  organizer('organizer', 'Organizer');

  const UserRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.apiValue == value,
      orElse: () => UserRole.attendee,
    );
  }
}

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.organizationName = '',
    this.city = '',
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String organizationName;
  final String city;

  bool get isOrganizer => role == UserRole.organizer;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      role: UserRole.fromString(json['role'] as String?),
      organizationName: (json['organizationName'] ?? '') as String,
      city: (json['city'] ?? '') as String,
    );
  }
}
