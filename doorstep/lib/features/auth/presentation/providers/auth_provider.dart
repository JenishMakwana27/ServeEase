import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../data/models/user_model.dart';
import 'auth_state.dart';

final secureStorageProvider = Provider<SecureStorage>((ref) => SecureStorage());
final dioClientProvider = Provider<DioClient>((ref) => DioClient());

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final client = ref.watch(dioClientProvider);
  return AuthNotifier(storage, client);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final SecureStorage _storage;
  final DioClient _client;
  
  // Set to true to bypass Firebase Auth verification during local development/simulation
  bool bypassFirebase = true;

  AuthNotifier(this._storage, this._client) : super(const AuthInitial()) {
    checkAuthStatus();
  }

  // Verify if a token is already stored and still valid
  Future<void> checkAuthStatus() async {
    try {
      final token = await _storage.getToken();
      if (token == null || token.isEmpty) {
        state = const AuthUnauthenticated();
        return;
      }

      // Verify token with backend profile call
      final response = await _client.dio.get('/api/profile');
      if (response.statusCode == 200) {
        final user = UserModel.fromJson(response.data);
        state = AuthAuthenticated(user: user, token: token);
      } else {
        await _storage.deleteToken();
        state = const AuthUnauthenticated();
      }
    } catch (e) {
      print('Check auth status failed: $e. Transitioning to unauthenticated.');
      // Delete token if it was invalid/expired
      await _storage.deleteToken();
      state = const AuthUnauthenticated();
    }
  }

  // Trigger Phone Number Verification
  Future<bool> sendOtp(String phoneNumber) async {
  print('[SEND OTP] Called with: $phoneNumber, bypassFirebase: $bypassFirebase');
  state = const AuthLoading();

  String formattedPhone = phoneNumber.trim();
  if (!formattedPhone.startsWith('+')) {
    formattedPhone = '+91$formattedPhone';
  }

  if (bypassFirebase) {
    await Future.delayed(const Duration(seconds: 1));
    state = AuthVerificationSent(
      verificationId: 'mock-verification-id-123',
      phoneNumber: formattedPhone,
    );
    return true;
  }

  try {
    bool sent = false;
    print('[SEND OTP] Calling FirebaseAuth.verifyPhoneNumber for: $formattedPhone');
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: formattedPhone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        print('[SEND OTP] verificationCompleted fired (auto-retrieval)');
        await _signInWithFirebaseCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        print('[SEND OTP] verificationFailed: ${e.code} - ${e.message}');
        state = AuthError('Firebase verification failed: ${e.message}');
        sent = false;
      },
      codeSent: (String verificationId, int? resendToken) {
        print('[SEND OTP] codeSent fired, verificationId: $verificationId');
        state = AuthVerificationSent(
          verificationId: verificationId,
          phoneNumber: formattedPhone,
        );
        sent = true;
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        print('[SEND OTP] codeAutoRetrievalTimeout fired');
      },
    );
    return sent;
  } catch (e) {
    print('[SEND OTP] Exception caught: $e');
    state = AuthError('Failed to send OTP: $e');
    return false;
  }
}

  // Verify OTP Code
  Future<bool> verifyOtp(String code) async {
    final currentState = state;
    if (currentState is! AuthVerificationSent) {
      state = const AuthError('State error: OTP verification initiated without sending OTP');
      return false;
    }

    state = const AuthLoading();

    try {
      String idToken = '';

      if (bypassFirebase) {
        // Mock token logic mapping mock numbers to roles or new users
        if (currentState.phoneNumber == '+919999999991') {
          idToken = 'mock-token-provider';
        } else if (currentState.phoneNumber == '+919999999992') {
          idToken = 'mock-token-provider2';
        } else if (currentState.phoneNumber == '+919876543210') {
          idToken = 'mock-token-customer';
        } else {
          // Default to simulated new user with the input phone number
          idToken = 'mock-token-new-user-${currentState.phoneNumber}';
        }
      } else {
        // Sign in to Firebase Auth using credential
        final credential = PhoneAuthProvider.credential(
          verificationId: currentState.verificationId,
          smsCode: code,
        );
        final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
        idToken = await userCredential.user?.getIdToken() ?? '';
      }

      if (idToken.isEmpty) {
        state = const AuthError('Failed to obtain Firebase ID token');
        return false;
      }

      // Call Express Backend to verify token and issue JWT
      final response = await _client.dio.post('/api/auth/verify-token', data: {
        'firebaseIdToken': idToken,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        final token = response.data['token'] as String;
        final user = UserModel.fromJson(response.data['user']);
        
        // Save token locally
        await _storage.saveToken(token);
        
        state = AuthAuthenticated(user: user, token: token);
        return true;
      } else {
        state = AuthError('Backend verification failed: ${response.data['error']}');
        return false;
      }
    } catch (e) {
      state = AuthError('OTP Verification failed: $e');
      return false;
    }
  }

  // Select User Role
  Future<bool> selectRole(String role, {String? serviceType}) async {
    final currentState = state;
    if (currentState is! AuthAuthenticated) {
      state = const AuthError('State error: Role selection requires authentication');
      return false;
    }

    state = const AuthLoading();

    try {
      final response = await _client.dio.post('/api/auth/select-role', data: {
        'role': role,
        if (serviceType != null) 'serviceType': serviceType,
      });

      if (response.statusCode == 200) {
        final token = response.data['token'] as String;
        final user = UserModel.fromJson(response.data['user']);
        
        await _storage.saveToken(token);
        state = AuthAuthenticated(user: user, token: token);
        return true;
      } else {
        state = AuthError('Role selection failed: ${response.data['error']}');
        return false;
      }
    } catch (e) {
      state = AuthError('Failed to submit role: $e');
      return false;
    }
  }

  // Update FCM device token
  Future<void> updateFcmToken(String fcmToken) async {
    if (state is! AuthAuthenticated) return;
    try {
      await _client.dio.post('/api/auth/fcm-token', data: {'fcmToken': fcmToken});
    } catch (e) {
      print('Failed to update FCM token on backend: $e');
    }
  }

  // Firebase Auto OTP Sign In helper
  Future<void> _signInWithFirebaseCredential(PhoneAuthCredential credential) async {
    try {
      state = const AuthLoading();
      final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final idToken = await userCredential.user?.getIdToken() ?? '';
      
      final response = await _client.dio.post('/api/auth/verify-token', data: {
        'firebaseIdToken': idToken,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        final token = response.data['token'] as String;
        final user = UserModel.fromJson(response.data['user']);
        await _storage.saveToken(token);
        state = AuthAuthenticated(user: user, token: token);
      }
    } catch (e) {
      state = AuthError('Auto sign-in failed: $e');
    }
  }

  // Logout
  Future<void> logout() async {
    state = const AuthLoading();
    try {
      await _storage.deleteToken();
      if (!bypassFirebase) {
        await FirebaseAuth.instance.signOut();
      }
      state = const AuthUnauthenticated();
    } catch (e) {
      state = AuthError('Logout failed: $e');
    }
  }
}
