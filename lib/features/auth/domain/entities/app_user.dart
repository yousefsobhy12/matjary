import 'package:equatable/equatable.dart';

/// The signed-in account, as the app needs to know it.
///
/// This is the auth identity only; the editable store profile lives in
/// `UserProfile` (the `public.profiles` row).
class AppUser extends Equatable {
  const new({required this.id, required this.email, this.fullName});

  final String id;
  final String email;

  /// From the sign-up metadata, until the profile row is loaded.
  final String? fullName;

  @override
  List<Object?> get props => [id, email, fullName];
}
