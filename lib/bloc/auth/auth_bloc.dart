import 'dart:convert';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:voice_recorder/core/base/api_end_points.dart';
import 'package:voice_recorder/core/base/base_http_service.dart';
import 'package:voice_recorder/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> with BaseHttpService {
  AuthBloc() : super(const AuthInitial()) {
    on<AuthEvent>((event, emit) {});
    on<SessionRequest>(_onSessionRequest);
    on<LoginWithGoogle>(_onLoginWithGoogle);
    on<LogOutRequest>(_onLogOutRequest);
    on<SetLoginInitial>(_setLoginInitial);
    on<LoginWithApple>(_onLoginWithApple);
    on<DeleteUser>(_onDeleteUser);
  }

  _setLoginInitial(SetLoginInitial event, Emitter<AuthState> emit) {
    emit(state.copyWith(status: AuthStatus.initial));
  }

  Future<void> _onSessionRequest(
      SessionRequest event, Emitter<AuthState> emit) async {
    try {
      emit(state.copyWith(status: AuthStatus.loading));
      
      // Check session from local storage - only need auth_token to validate session
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');
      
      print("Checking session - Token exists: ${token != null && token.isNotEmpty}");
      
      if (token != null && token.isNotEmpty) {
        // Valid session exists - user is logged in
        print("Session valid - User is logged in");
        
        // Get user ID if available
        String? userId = prefs.getString('user_id');
        
        // Create a minimal user object
        User user = User(
          id: userId ?? '',
          email: '', // These will be populated if needed from UserPreferencesService
          firstName: '',
          lastName: '',
        );
        
        event.onSuccess(user);
        emit(state.copyWith(
            status: AuthStatus.success, token: token, user: user));
      } else {
        print("No valid session - User not logged in");
        emit(state.copyWith(status: AuthStatus.failure));
      }
    } catch (e) {
      print(e);
      print('--------------- ERROR SESSION REQUEST ---------------');
      emit(state.copyWith(status: AuthStatus.failure));
    }
  }

  Future<void> _onLoginWithGoogle(
      LoginWithGoogle event, Emitter<AuthState> emit) async {
    try {
      emit(state.copyWith(status: AuthStatus.loading));
      var resp = await post(
        url: await ApiEndPoints.googleLogin,
        body: {
          "email": event.email,
          "firebaseUserId": event.firebaseUserId,
        },
        customHeader: {
          "google-id-token": event.googleIdToken,
        },
      );

      if (resp != null) {
        if (resp.statusCode == 200) {
          Map<String, dynamic> data = jsonDecode(resp.body);
          var token = resp.headers["x-auth-token"];
          print("auth token: $token");

          var id = data["_id"];
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token ?? '');
          if (id != null) {
            await prefs.setString('user_id', id.toString());
          }
          User user = User.fromJson(data);
          event.onSuccess(user);
          emit(state.copyWith(
            status: AuthStatus.success,
            token: token,
            user: user,
          ));
        } else {
          print(resp.statusCode);
          var data = jsonDecode(resp.body);
          print("Google Login Error: ${resp.body}");
          event.onError(data["message"] ?? 'Login failed');
          emit(state.copyWith(status: AuthStatus.failure));
        }
      } else {
        event.onError('Something went wrong!');
        emit(state.copyWith(status: AuthStatus.failure));
      }
    } catch (e) {
      if (kDebugMode) {
        print(e);
        print('---------------- ERROR LOGIN WITH GOOGLE ----------------');
      }
      event.onError('Something went wrong!');
      emit(state.copyWith(status: AuthStatus.failure));
    }
  }

  Future<void> _onLoginWithApple(
      LoginWithApple event, Emitter<AuthState> emit) async {
    try {
      emit(state.copyWith(status: AuthStatus.loading));
      var resp = await post(
        url: await ApiEndPoints.appleLogin,
        body: {
          if (event.firstName.isNotEmpty) "firstName": event.firstName,
          if (event.lastName.isNotEmpty) "lastName": event.lastName,
          if (event.email.isNotEmpty) "email": event.email,
          "firebaseUserId": event.firebaseUserId,
          "deviceId": event.deviceId,
          "guestId": event.oldUserId,
          if (event.pushToken.isNotEmpty) "pushToken": event.pushToken,
        },
        customHeader: {
          "apple-id-token": event.appleIdToken,
        },
      );
      if (resp != null) {
        if (resp.statusCode == 200) {
          Map<String, dynamic> data = jsonDecode(resp.body);
          var token = resp.headers["x-auth-token"];
          var id = data["_id"];
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token ?? '');
          if (id != null) {
            await prefs.setString('user_id', id.toString());
          }

          User user = User.fromJson(data);
          event.onSuccess(user);
          emit(state.copyWith(
            status: AuthStatus.success,
            token: token,
            user: user,
          ));
        } else {
          print("Apple Login Error: ${resp.body}");
          print(resp.statusCode);
          Map<String, dynamic> data = jsonDecode(resp.body);
          event.onError(data["message"] ?? 'Login failed');
          emit(state.copyWith(status: AuthStatus.failure));
        }
      } else {
        event.onError('Something went wrong, please try again after sometime');
        emit(state.copyWith(status: AuthStatus.failure));
      }
    } catch (e) {
      if (kDebugMode) {
        print(e);
        print('---------------- ERROR LOGIN WITH APPLE ----------------');
      }
      event.onError('Something went wrong, please try again after sometime');
      emit(state.copyWith(status: AuthStatus.failure));
    }
  }

  Future<void> _onLogOutRequest(
    LogOutRequest event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(state.copyWith(status: AuthStatus.loading));
      var resp = await post(
        url: await ApiEndPoints.logOut,
        body: {
          "pushToken": event.fcmToken,
        },
      );
      if (resp != null) {
        if (resp.statusCode == 200) {
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.remove('auth_token');
          await prefs.remove('user_id');
          await prefs.remove('user_data');
          event.onSuccess();
          emit(state.copyWith(status: AuthStatus.success));
        } else {
          print(resp.statusCode);
          print("Logout Error: ${resp.body}");
          emit(state.copyWith(status: AuthStatus.failure));
        }
      } else {
        emit(state.copyWith(status: AuthStatus.failure));
      }
    } catch (e) {
      if (kDebugMode) {
        print(e);
        print('------------- ERROR LOGOUT -------------');
      }
      emit(state.copyWith(status: AuthStatus.failure));
    }
  }

  Future<void> _onDeleteUser(DeleteUser event, Emitter<AuthState> emit) async {
    try {
      emit(state.copyWith(status: AuthStatus.loading));
      var resp = await delete(url: ApiEndPoints.deleteUser + event.userId);

      if (resp != null) {
        if (resp.statusCode == 200) {
          var data = jsonDecode(resp.body);
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.clear();
          event.onSuccess(data["message"] ?? 'User deleted successfully');
          emit(state.copyWith(status: AuthStatus.success));
        } else {
          print("Delete Error: ${resp.body}");
          print(resp.statusCode);
          var data = jsonDecode(resp.body);
          event.onError(data["message"] ?? 'Delete failed');
          emit(state.copyWith(status: AuthStatus.failure));
        }
      } else {
        event.onError('Something went wrong, please try again');
        emit(state.copyWith(status: AuthStatus.failure));
      }
    } catch (e) {
      print(e);
      print('---------------- ERROR DELETE USER ------------------');
      event.onError('Something went wrong, please try again');
      emit(state.copyWith(status: AuthStatus.failure));
    }
  }
}
