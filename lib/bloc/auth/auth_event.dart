part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class SetLoginInitial extends AuthEvent {}

class SessionRequest extends AuthEvent {
  final Function(User user) onSuccess;

  const SessionRequest({required this.onSuccess});

  @override
  List<Object?> get props => [];
}

class LoginWithGoogle extends AuthEvent {
  final String firstName;
  final String lastName;
  final String email;
  final String deviceId;
  final String firebaseUserId;
  final String googleIdToken;
  final String pushToken;
  final String oldUserId;
  final Function(User user) onSuccess;
  final Function(String message) onError;

  const LoginWithGoogle({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.deviceId,
    required this.firebaseUserId,
    required this.googleIdToken,
    required this.pushToken,
    required this.oldUserId,
    required this.onSuccess,
    required this.onError,
  });

  @override
  List<Object?> get props => [
        firstName,
        lastName,
        email,
        deviceId,
        firebaseUserId,
        googleIdToken,
        pushToken,
        oldUserId,
      ];
}

class LoginWithApple extends AuthEvent {
  final String firstName;
  final String lastName;
  final String email;
  final String deviceId;
  final String firebaseUserId;
  final String appleIdToken;
  final String pushToken;
  final String oldUserId;
  final Function(User user) onSuccess;
  final Function(String message) onError;

  const LoginWithApple({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.deviceId,
    required this.firebaseUserId,
    required this.appleIdToken,
    required this.pushToken,
    required this.oldUserId,
    required this.onSuccess,
    required this.onError,
  });

  @override
  List<Object?> get props => [
        firstName,
        lastName,
        email,
        deviceId,
        firebaseUserId,
        appleIdToken,
        pushToken,
        oldUserId,
      ];
}

class LogOutRequest extends AuthEvent {
  final String fcmToken;
  final VoidCallback onSuccess;

  const LogOutRequest({required this.fcmToken, required this.onSuccess});

  @override
  List<Object?> get props => [fcmToken];
}

class DeleteUser extends AuthEvent {
  final String userId;
  final Function(String message) onSuccess;
  final Function(String message) onError;

  const DeleteUser({
    required this.userId,
    required this.onSuccess,
    required this.onError,
  });

  @override
  List<Object?> get props => [userId];
}
