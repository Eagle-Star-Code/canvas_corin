class UserModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String userId;
  final bool isSalesman;
  final String salescode;
  final String avatarOriginal;
  final bool emailVerified;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.userId,
    required this.isSalesman,
    required this.salescode,
    required this.avatarOriginal,
    required this.emailVerified,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      address: json['address'],
      userId: json['user_id'],
      isSalesman: json['is_salesman'],
      salescode: json['salescode'],
      avatarOriginal: json['avatar_original'],
      emailVerified: json['email_verified'],
    );
  }
}
