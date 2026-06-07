import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../models/app_user.dart';
import 'firestore_service.dart';

/// Error de autenticación con mensaje legible para mostrar en la UI.
class AuthFailure implements Exception {
  final String message;
  AuthFailure(this.message);
  @override
  String toString() => message;
}

/// Autenticación con Firebase Auth (email/password) + perfil en Firestore.
///
/// El login visual es por **username**: se busca el email del usuario en
/// Firestore y luego se hace signInWithEmailAndPassword.
class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _fs = FirestoreService.instance;

  /// Perfil del usuario con sesión activa (cacheado tras resolverlo).
  AppUser? currentAppUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentFirebaseUser => _auth.currentUser;

  /// Carga el perfil de Firestore para el usuario de Firebase actual.
  Future<AppUser?> resolveProfile(User firebaseUser) async {
    final profile = await _fs.getUser(firebaseUser.uid);
    currentAppUser = profile;
    return profile;
  }

  // ------------------------------- Login -------------------------------

  /// Inicia sesión con username + contraseña.
  /// Lanza [AuthFailure] con un mensaje claro si algo falla.
  Future<AppUser> signInWithUsername(String username, String password) async {
    final found = await _fs.findByUsername(username);
    if (found == null || found.deleted) {
      throw AuthFailure('El usuario no existe.');
    }
    if (!found.active) {
      throw AuthFailure('Usuario inactivo. Contacte al administrador.');
    }

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: found.email,
        password: password,
      );
      final profile = await _fs.getUser(cred.user!.uid) ?? found;

      // Doble validación: si fue inactivado o eliminado, no permitir continuar.
      if (profile.deleted) {
        await signOut();
        throw AuthFailure('El usuario no existe.');
      }
      if (!profile.active) {
        await signOut();
        throw AuthFailure('Usuario inactivo. Contacte al administrador.');
      }

      currentAppUser = profile;
      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    }
  }

  Future<void> signOut() async {
    currentAppUser = null;
    await _auth.signOut();
  }

  // -------------------------- Crear usuarios ---------------------------

  /// Crea una cuenta (Auth) + documento (Firestore) para un nuevo usuario.
  ///
  /// SOLUCIÓN MVP para no cerrar la sesión del admin: el registro se hace en
  /// una **app secundaria** de Firebase (`userCreator`). Crear un usuario con
  /// la instancia primaria de FirebaseAuth cambiaría la sesión actual al nuevo
  /// usuario; usando una instancia aislada, el admin permanece logueado.
  ///
  /// Lanza [AuthFailure] si el username/email ya existe o falla el registro.
  Future<void> createAccountAndProfile({
    required String username,
    required String email,
    required String password,
    required String role,
    required String createdByUsername,
  }) async {
    if (await _fs.usernameExists(username)) {
      throw AuthFailure('Ese nombre de usuario ya existe.');
    }

    FirebaseApp? secondary;
    try {
      secondary = await Firebase.initializeApp(
        name: 'userCreator',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final secAuth = FirebaseAuth.instanceFor(app: secondary);
      final cred = await secAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _fs.createUserDoc(
        uid: cred.user!.uid,
        username: username,
        email: email,
        role: role,
        active: true,
        createdBy: createdByUsername,
      );
      await secAuth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    } finally {
      await secondary?.delete();
    }
  }

  // --------------------------- Admin inicial ---------------------------

  static const String initialAdminUsername = 'admin';
  static const String initialAdminEmail = 'admin@twomarkets.app';
  static const String initialAdminPassword = '123456';

  /// Crea el administrador inicial SOLO si todavía no existe ningún admin.
  /// Devuelve un mensaje describiendo el resultado (idempotente).
  Future<String> ensureInitialAdmin() async {
    if (await _fs.anyAdminExists()) {
      return 'El administrador ya existe. Inicia sesión con admin / 123456.';
    }

    FirebaseApp? secondary;
    try {
      secondary = await Firebase.initializeApp(
        name: 'adminSeeder',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final secAuth = FirebaseAuth.instanceFor(app: secondary);

      String uid;
      try {
        final cred = await secAuth.createUserWithEmailAndPassword(
          email: initialAdminEmail,
          password: initialAdminPassword,
        );
        uid = cred.user!.uid;
      } on FirebaseAuthException catch (e) {
        // La cuenta de Auth ya existía pero faltaba el documento Firestore:
        // iniciamos sesión para recuperar el uid y completar el perfil.
        if (e.code == 'email-already-in-use') {
          final cred = await secAuth.signInWithEmailAndPassword(
            email: initialAdminEmail,
            password: initialAdminPassword,
          );
          uid = cred.user!.uid;
        } else {
          rethrow;
        }
      }

      await _fs.createUserDoc(
        uid: uid,
        username: initialAdminUsername,
        email: initialAdminEmail,
        role: UserRole.admin,
        active: true,
        createdBy: null,
      );
      await secAuth.signOut();
      return 'Administrador creado. Inicia sesión con admin / 123456.';
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    } finally {
      await secondary?.delete();
    }
  }

  // ------------------------------ Helpers ------------------------------

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Contraseña incorrecta.';
      case 'user-not-found':
        return 'El usuario no existe.';
      case 'user-disabled':
        return 'Cuenta deshabilitada.';
      case 'invalid-email':
        return 'Email inválido.';
      case 'email-already-in-use':
        return 'Ese email ya está registrado.';
      case 'weak-password':
        return 'La contraseña es demasiado débil (mínimo 6 caracteres).';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera un momento.';
      case 'network-request-failed':
        return 'Sin conexión. Revisa tu internet.';
      default:
        return e.message ?? 'Error de autenticación (${e.code}).';
    }
  }
}
