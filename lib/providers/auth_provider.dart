import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';

// Auth state variants
sealed class AuthState {
  const AuthState();
}

class AuthStateInitial extends AuthState {
  const AuthStateInitial();
}

class AuthStateLoading extends AuthState {
  const AuthStateLoading();
}

class AuthStateAuthenticated extends AuthState {
  final UserModel user;
  const AuthStateAuthenticated(this.user);
}

class AuthStateError extends AuthState {
  final String message;
  const AuthStateError(this.message);
}

// Firebase Auth Provider
final firebaseAuthProvider =
    Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);

// Firestore Service Provider
final firestoreServiceProvider =
    Provider<FirestoreService>((ref) => FirestoreService());

// Main Auth Provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final firebaseAuth = ref.watch(firebaseAuthProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  final notifier = AuthNotifier(firebaseAuth, firestoreService);

  // ✅ Correct way to handle cleanup in Riverpod
  ref.onDispose(() {
    notifier.disposeSubscription();
  });

  return notifier;
});

class AuthNotifier extends StateNotifier<AuthState> {
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService;
  StreamSubscription<User?>? _authSubscription;

  AuthNotifier(this._auth, this._firestoreService)
      : super(const AuthStateInitial()) {
    _listenToAuthChanges();
  }

  void _listenToAuthChanges() {
    _authSubscription = _auth.authStateChanges().listen((User? user) async {
      if (user == null) {
        state = const AuthStateInitial();
      } else {
        state = const AuthStateLoading();
        try {
          final userModelStream = _firestoreService.getUserStream(user.uid);
          final userModel = await userModelStream.first;

          if (userModel != null) {
            state = AuthStateAuthenticated(userModel);
          } else {
            final defaultUser = UserModel(
              uid: user.uid,
              email: user.email ?? '',
              firstName: user.displayName?.split(' ').firstOrNull ?? '',
              lastName: user.displayName?.split(' ').skip(1).join(' ') ?? '',
              branchId: '',
              branchName: 'No branch assigned',
              role: 'employee',
            );
            await _firestoreService.createUser(defaultUser);
            state = AuthStateAuthenticated(defaultUser);
          }
        } catch (e) {
          state = AuthStateError('Failed to load user: ${e.toString()}');
        }
      }
    });
  }

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signInWithEmailAndPassword(String email, String password) async {
    try {
      state = const AuthStateLoading();
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      final message = _getAuthErrorMessage(e.code);
      state = AuthStateError(message);
      rethrow;
    } catch (e) {
      state = const AuthStateError('An unexpected error occurred');
      rethrow;
    }
  }

  Future<void> registerWithEmailAndPassword(
    String email,
    String password,
    String firstName,
    String lastName,
  ) async {
    try {
      state = const AuthStateLoading();
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        final newUser = UserModel(
          uid: user.uid,
          email: email,
          firstName: firstName,
          lastName: lastName,
          branchId: '',
          branchName: 'No branch assigned',
          role: 'employee',
        );
        await _firestoreService.createUser(newUser);
      }
    } on FirebaseAuthException catch (e) {
      final message = _getAuthErrorMessage(e.code);
      state = AuthStateError(message);
      rethrow;
    } catch (e) {
      state = const AuthStateError('Registration failed');
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    state = const AuthStateInitial();
  }

  void disposeSubscription() {
    _authSubscription?.cancel();
  }

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'Email already registered';
      case 'weak-password':
        return 'Password is too weak';
      case 'invalid-email':
        return 'Invalid email format';
      case 'network-request-failed':
        return 'Network error. Check your connection';
      default:
        return 'Authentication error';
    }
  }
}
