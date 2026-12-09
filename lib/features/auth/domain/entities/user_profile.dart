import 'package:equatable/equatable.dart';

/// The customer's store profile: their `public.profiles` row plus the
/// account email, which lives on the auth user rather than the row.
class UserProfile extends Equatable {
  const new({
    required this.id,
    required this.email,
    this.fullName,
    this.phone,
    this.avatarUrl,
  });

  final String id;
  final String email;
  final String? fullName;
  final String? phone;
  final String? avatarUrl;

  /// What to greet the user with: their name, or the email's local part
  /// while no name is saved yet.
  String get displayName {
    final name = fullName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return email.split('@').first;
  }

  @override
  List<Object?> get props => [id, email, fullName, phone, avatarUrl];
}
