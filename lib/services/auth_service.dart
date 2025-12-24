import "package:firebase_auth/firebase_auth.dart";
import "package:cloud_firestore/cloud_firestore.dart";

class AuthService {
final FirebaseAuth _auth = FirebaseAuth.instance;
final FirebaseFirestore _firestore = FirebaseFirestore.instance;
User? get currentUser => _auth.currentUser;
Stream<User?> get authStateChanges => _auth.authStateChanges();

// sign up
Future<UserCredential> signUpWithEmailAndPassword(
String email,
String password,
) async {
try {
UserCredential userCredential = await _auth
.createUserWithEmailAndPassword(email: email, password: password);
await _firestore.collection('users').doc(userCredential.user!.uid).set({
'email': email,
"createAt": FieldValue.serverTimestamp(),
});
return userCredential;
} on FirebaseAuthException catch (e) {
if (e.code == 'weak-password') {
throw Exception('The password provided is too weak.');
} else if (e.code == 'email-already-in-use') {
throw Exception('The account already exists for that email.');
}
throw Exception('Failed to create user: ${e.message}');
} catch (e) {
throw Exception('Failed to create user: $e');
}
}
// sign in
Future<UserCredential> signInWithEmailAndPassword(
String email,
String password,
) async {
try {
return await _auth.signInWithEmailAndPassword(
email: email,
password: password,
);
} on FirebaseAuthException catch (e) {
if (e.code == 'user-not-found') {
throw Exception('No user found for that email.');
} else if (e.code == 'wrong-password') {
throw Exception('Wrong password provided for that user.');
}
throw Exception('Failed to sign in: ${e.message}');
} catch (e) {
throw Exception('Failed to sign in: $e');
}
}
// sign out
Future<void> signOut() async {
await _auth.signOut();
}
}