import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import 'game_home.dart';
import 'user_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _registerUsernameController =
      TextEditingController();
  final TextEditingController _loginUsernameController =
      TextEditingController();
  final TextEditingController _loginUidController = TextEditingController();

  bool _isLoading = false;
  bool _isLoginMode = false;

  // Admin credentials
  static const String _adminUsername = 'admin';
  static const String _adminUid = '232777334';

  @override
  void initState() {
    super.initState();
    _checkExistingLogin();
  }

  // Check if user is already logged in
  Future<void> _checkExistingLogin() async {
    final credentials = await UserService.getSavedLoginCredentials();
    if (credentials != null && mounted) {
      final username = credentials['username']!;
      final uid = credentials['uid']!;
      final userDocId = credentials['userDocId']!;
      final firebaseAuthUid = credentials['firebaseAuthUid']!;

      // Verify the user still exists in Firestore
      try {
        final userDoc = await UserService.getUserByUid(uid);
        if (userDoc != null) {
          print('✅ Auto-login successful for: $username');
          _navigateToGameHome(
            username: username,
            uid: uid,
            userDocId: userDocId,
            firebaseAuthUid: firebaseAuthUid,
          );
        } else {
          // User doesn't exist in Firestore anymore, clear credentials
          await UserService.clearLoginCredentials();
        }
      } catch (e) {
        print('❌ Auto-login failed: $e');
        await UserService.clearLoginCredentials();
      }
    }
  }

  // Generate 9-digit random UID
  String _generateRandomUid() {
    final random = Random();
    return (100000000 + random.nextInt(900000000)).toString();
  }

  Future<Map<String, dynamic>?> _generateUserData(String baseName) async {
    try {
      // Generate unique username
      String displayName = baseName;
      int usernameCounter = 1;

      while (true) {
        final existingUser = await UserService.getUserByUsername(displayName);
        if (existingUser == null) break;
        usernameCounter++;
        displayName = '$baseName#$usernameCounter';
      }

      // Generate unique 9-digit UID
      String uid;
      while (true) {
        uid = _generateRandomUid();
        final existingUser = await UserService.getUserByUid(uid);
        if (existingUser == null) break;
      }

      return {
        'username': displayName,
        'uid': uid,
        'highScore': 0,
        'gamesPlayed': 0,
        'isAdmin': false,
        'createdAt': FieldValue.serverTimestamp(),
      };
    } catch (e) {
      print('Error generating user data: $e');
      return null;
    }
  }

  Future<void> _registerUser() async {
    if (_registerUsernameController.text.trim().isEmpty) {
      _showError('Please enter a username!');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Generate user data
      final baseName = _registerUsernameController.text.trim();
      final userData = await _generateUserData(baseName);

      if (userData == null) {
        throw Exception('Failed to generate user data');
      }

      // Store user in Firestore
      final userDocRef =
          await FirebaseFirestore.instance.collection('users').add(userData);

      // Save login credentials
      await UserService.saveLoginCredentials(
        userData['username'],
        userData['uid'],
        userDocRef.id,
        userData['uid'], // Use UID as firebaseAuthUid for regular users
      );

      // Show success with UID
      if (mounted) {
        _showUidSuccessDialog(
          userData['username'],
          userData['uid'],
          userDocRef.id,
        );
      }
    } catch (e) {
      if (mounted) {
        _showError('Registration failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loginUser() async {
    if (_loginUsernameController.text.trim().isEmpty ||
        _loginUidController.text.trim().isEmpty) {
      _showError('Please enter both username and UID!');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final username = _loginUsernameController.text.trim();
      final uid = _loginUidController.text.trim();

      print('🔐 Attempting login for username: $username, UID: $uid');

      // Check if it's admin login
      if (username == _adminUsername && uid == _adminUid) {
        print('👑 Admin login detected');
        await _handleAdminLogin();
        return;
      }

      // Regular user login
      await _handleRegularUserLogin(username, uid);
    } catch (e) {
      print('❌ Login error: $e');
      if (mounted) {
        _showError('Login failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleAdminLogin() async {
    try {
      print('✅ Admin login successful');

      // Check if admin user exists in Firestore, if not create it
      final adminUser = await UserService.getUserByUid(_adminUid);

      String userDocId;
      if (adminUser == null) {
        // Create admin user in Firestore
        final docRef =
            await FirebaseFirestore.instance.collection('users').add({
          'username': _adminUsername,
          'uid': _adminUid,
          'highScore': 0,
          'gamesPlayed': 0,
          'isAdmin': true,
          'createdAt': FieldValue.serverTimestamp(),
          'lastLoginAt': FieldValue.serverTimestamp(),
        });
        userDocId = docRef.id;
        print('✅ Admin user created in Firestore');
      } else {
        // Update existing admin user
        userDocId = adminUser.id;
        await adminUser.reference.update({
          'lastLoginAt': FieldValue.serverTimestamp(),
        });
        print('✅ Admin user updated in Firestore');
      }

      // Save admin login credentials
      await UserService.saveLoginCredentials(
        _adminUsername,
        _adminUid,
        userDocId,
        'admin', // Special ID for admin
      );

      // Navigate to game home
      _navigateToGameHome(
        username: _adminUsername,
        uid: _adminUid,
        userDocId: userDocId,
        firebaseAuthUid: 'admin',
      );
    } catch (e) {
      print('❌ Admin login error: $e');
      rethrow;
    }
  }

  Future<void> _handleRegularUserLogin(String username, String uid) async {
    try {
      // Find user in Firestore using the 9-digit UID
      final userDoc = await UserService.getUserByUid(uid);

      if (userDoc == null) {
        throw Exception('User not found - please check your UID');
      }

      final userData = userDoc.data() as Map<String, dynamic>;

      if (userData['username'] != username) {
        throw Exception('Username and UID do not match');
      }

      // Update last login time
      await userDoc.reference.update({
        'lastLoginAt': FieldValue.serverTimestamp(),
      });

      // Save login credentials
      await UserService.saveLoginCredentials(
        username,
        uid,
        userDoc.id,
        uid, // Use UID as firebaseAuthUid
      );

      print('✅ User login successful');

      // Navigate to game home
      _navigateToGameHome(
        username: username,
        uid: uid,
        userDocId: userDoc.id,
        firebaseAuthUid: uid,
      );
    } catch (e) {
      print('❌ Regular user login error: $e');
      rethrow;
    }
  }

  void _navigateToGameHome({
    required String username,
    required String uid,
    required String userDocId,
    required String firebaseAuthUid,
  }) {
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => GameHomePage(
            username: username,
            uid: uid,
            userDocId: userDocId,
            firebaseAuthUid: firebaseAuthUid,
          ),
        ),
        (route) => false,
      );
    }
  }

  void _showUidSuccessDialog(String username, String uid, String userDocId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFFF5E6D3),
        title: Text(
          'Registration Successful!',
          style: TextStyle(
            color: Color(0xFF5D4037),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Username: $username',
              style: TextStyle(color: Color(0xFF5D4037)),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'UID: $uid',
                  style: TextStyle(
                    color: Color(0xFF5D4037),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.copy, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: uid));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('UID copied to clipboard!')),
                    );
                  },
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              'Please save your UID! You will need it to login.',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _navigateToGameHome(
                username: username,
                uid: uid,
                userDocId: userDocId,
                firebaseAuthUid: uid,
              );
            },
            child: Text(
              'CONTINUE TO GAME',
              style: TextStyle(color: Color(0xFF8B5A2B)),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Color(0xFFF5E6D3),
          title: Text('Error', style: TextStyle(color: Color(0xFF5D4037))),
          content: Text(message, style: TextStyle(color: Color(0xFF5D4037))),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('OK', style: TextStyle(color: Color(0xFF8B5A2B))),
            ),
          ],
        ),
      );
    }
  }

  void _switchMode() {
    setState(() {
      _isLoginMode = !_isLoginMode;
      // Clear controllers when switching modes
      _registerUsernameController.clear();
      _loginUsernameController.clear();
      _loginUidController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Color(0xFFF5E6D3),
      child: Container(
        padding: const EdgeInsets.all(30),
        width: MediaQuery.of(context).size.width * 0.8,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            Text(
              _isLoginMode ? 'Welcome Back!' : 'Hello! Welcome to Blockademia',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF5D4037),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _isLoginMode
                  ? 'Enter your credentials'
                  : 'What should we call you?',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF8B5A2B),
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            if (_isLoginMode) ..._buildLoginForm(),
            if (!_isLoginMode) ..._buildRegisterForm(),

            const SizedBox(height: 20),

            // Switch Mode Button
            TextButton(
              onPressed: _isLoading ? null : _switchMode,
              child: Text(
                _isLoginMode
                    ? 'Don\'t have an account? Register'
                    : 'Already have an account? Login',
                style: TextStyle(color: Color(0xFF8B5A2B)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildRegisterForm() {
    return [
      TextField(
        controller: _registerUsernameController,
        decoration: InputDecoration(
          labelText: 'Your Name',
          labelStyle: TextStyle(color: Color(0xFF8B5A2B)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Color(0xFF5D4037), width: 2),
          ),
        ),
        style: TextStyle(color: Color(0xFF5D4037)),
        onSubmitted: (_) => _registerUser(),
      ),
      const SizedBox(height: 30),
      _isLoading
          ? CircularProgressIndicator(color: Color(0xFF8B5A2B))
          : ElevatedButton(
              onPressed: _registerUser,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF8B5A2B),
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Start Playing!',
                style: TextStyle(color: Colors.white),
              ),
            ),
      const SizedBox(height: 15),
      Text(
        'We\'ll create a unique 9-digit UID for you',
        style: TextStyle(fontSize: 12, color: Color(0xFFA1887F)),
      ),
    ];
  }

  List<Widget> _buildLoginForm() {
    return [
      TextField(
        controller: _loginUsernameController,
        decoration: InputDecoration(
          labelText: 'Username',
          labelStyle: TextStyle(color: Color(0xFF8B5A2B)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Color(0xFF5D4037), width: 2),
          ),
        ),
        style: TextStyle(color: Color(0xFF5D4037)),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _loginUidController,
        decoration: InputDecoration(
          labelText: '9-digit UID',
          labelStyle: TextStyle(color: Color(0xFF8B5A2B)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Color(0xFF5D4037), width: 2),
          ),
        ),
        keyboardType: TextInputType.number,
        style: TextStyle(color: Color(0xFF5D4037)),
        onSubmitted: (_) => _loginUser(),
      ),
      const SizedBox(height: 30),
      _isLoading
          ? CircularProgressIndicator(color: Color(0xFF8B5A2B))
          : ElevatedButton(
              onPressed: _loginUser,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF8B5A2B),
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('Login', style: TextStyle(color: Colors.white)),
            ),
    ];
  }
}
