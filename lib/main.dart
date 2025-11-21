import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ADD THIS IMPORT
import 'welcomepage.dart';
import 'login_page.dart';
import 'game_home.dart';
import 'user_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(BlockademiaApp());
}

class BlockademiaApp extends StatelessWidget {
  const BlockademiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blockademia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.brown),
      home: AuthWrapper(),
      routes: {
        '/login': (context) => LoginPage(),
        '/welcome': (context) => WelcomePage(),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: Color(0xFF2E1E0F),
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          // User is logged in, redirect to GameHomePage
          return FutureBuilder<DocumentSnapshot?>(
            future: UserService.getUserByFirebaseAuthUid(snapshot.data!.uid),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return Scaffold(
                  backgroundColor: Color(0xFF2E1E0F),
                  body: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                );
              }

              if (userSnapshot.hasData && userSnapshot.data != null) {
                final userData =
                    userSnapshot.data!.data() as Map<String, dynamic>;
                return GameHomePage(
                  username: userData['username'],
                  uid: userData['uid'],
                  userDocId: userSnapshot.data!.id,
                  firebaseAuthUid: snapshot.data!.uid,
                );
              } else {
                // User data not found, go to login
                return LoginPage();
              }
            },
          );
        } else {
          // User is not logged in, go to welcome page
          return WelcomePage();
        }
      },
    );
  }
}
