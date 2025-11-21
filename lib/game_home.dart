import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game_page.dart';
import 'rules_instruction_page.dart';
import 'user_service.dart';
import 'global_audio_service.dart';
import 'admin_service.dart';
import 'pdf_report_service.dart';
import 'survey_service.dart';
import 'welcomepage.dart';

class GameHomePage extends StatefulWidget {
  final String username;
  final String uid;
  final String userDocId;
  final String firebaseAuthUid;

  const GameHomePage({
    super.key,
    required this.username,
    required this.uid,
    required this.userDocId,
    required this.firebaseAuthUid,
  });

  @override
  State<GameHomePage> createState() => _GameHomePageState();
}

class _GameHomePageState extends State<GameHomePage> {
  final GlobalAudioService _audioService = GlobalAudioService();
  bool _isLoading = false;
  Map<String, dynamic> _userStats = {'highScore': 0, 'gamesPlayed': 0};
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadUserStats();
    _checkAdminStatus();
    _audioService.playBackgroundMusic();
  }

  void _loadUserStats() async {
    final stats = await UserService.getUserStats(widget.uid);
    if (stats != null && mounted) {
      setState(() {
        _userStats = stats;
      });
    }
  }

  void _checkAdminStatus() async {
    final isAdmin = await AdminService.isAdmin(widget.username, widget.uid);
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
      });
    }
  }

  void _toggleMusic(bool value) {
    _audioService.setMusicEnabled(value);
    setState(() {});
  }

  void _toggleSound(bool value) {
    _audioService.setSoundEnabled(value);
    setState(() {});
  }

  void _navigateToGameModeSelection() async {
    await _audioService.playSound('click');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => GameModeSelectionDialog(
        onModeSelected: (gameMode, selectedTime) {
          Navigator.of(context).pop(); // Close the dialog first
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => GamePage(
                username: widget.username,
                gameMode: gameMode,
                selectedTime: selectedTime,
                uid: widget.uid,
              ),
            ),
          );
        },
      ),
    );
  }

  void _navigateToRules() async {
    await _audioService.playSound('click');
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => RuleInstructionPage()));
  }

  // ADD THESE TWO METHODS FOR PDF GENERATION
  void _generatePdfReport() async {
    await _audioService.playSound('click');

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Generating PDF report...'),
          backgroundColor: Colors.blue,
        ),
      );

      await PdfReportService.openGeneratedPdf();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF report generated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showSurveyStats() async {
    await _audioService.playSound('click');

    final stats = await SurveyService.getSurveyStats();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFFF5E6D3),
        title: Text('Survey Statistics'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total Responses: ${stats['total']}'),
              Text('Yes: ${stats['yesCount']} (${stats['yesPercentage']}%)'),
              Text('No: ${stats['noCount']} (${stats['noPercentage']}%)'),
              SizedBox(height: 20),
              Text(
                'Recent Responses:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...stats['allResponses']
                  .take(5)
                  .map(
                    (response) => ListTile(
                      dense: true,
                      leading: Icon(
                        response['answer'] == 'Y'
                            ? Icons.thumb_up
                            : Icons.thumb_down,
                        color: response['answer'] == 'Y'
                            ? Colors.green
                            : Colors.red,
                      ),
                      title: Text(response['username']),
                      subtitle: Text('UID: ${response['uid']}'),
                      trailing: Text(
                        response['answer'],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: response['answer'] == 'Y'
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  void _showPreviewData() async {
    await _audioService.playSound('click');

    // Show a dialog with user data preview
    final usersData = await AdminService.getAllUsersData();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFFF5E6D3),
        title: Text('User Data Preview'),
        content: Container(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: usersData.length,
            itemBuilder: (context, index) {
              final user = usersData[index];
              return ListTile(
                title: Text(user['username'] ?? 'No Name'),
                subtitle: Text('UID: ${user['uid']}'),
                trailing: Text('Score: ${user['highScore'] ?? 0}'),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  void _deleteAccount() async {
    // Check if trying to delete predefined admin account
    if (UserService.isPredefinedAdminAccount(widget.uid)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Admin accounts cannot be deleted'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await _audioService.playSound('click');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFFF5E6D3),
        title: Text(
          'Delete Account?',
          style: TextStyle(
            color: Color(0xFF5D4037),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'This will permanently delete your account and all your data. This action cannot be undone.',
          style: TextStyle(color: Color(0xFF5D4037)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('CANCEL', style: TextStyle(color: Color(0xFF8B5A2B))),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              setState(() => _isLoading = true);

              final success = await UserService.deleteAccount(
                widget.uid,
                widget.firebaseAuthUid,
              );

              setState(() => _isLoading = false);

              if (success && mounted) {
                // Navigate to WelcomePage
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => WelcomePage()),
                  (route) => false,
                );
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to delete account'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: Text(
              'DELETE',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _logout() async {
    await _audioService.playSound('click');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFFF5E6D3),
        title: Text(
          'Logout?',
          style: TextStyle(
            color: Color(0xFF5D4037),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Color(0xFF5D4037)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('CANCEL', style: TextStyle(color: Color(0xFF8B5A2B))),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await UserService.logout();

              // Navigate to WelcomePage and remove all previous routes
              if (mounted) {
                _navigateToWelcomePage();
              }
            },
            child: Text(
              'LOGOUT',
              style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToWelcomePage() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => WelcomePage()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF2E1E0F),
      drawer: _buildSidebar(context),
      body: SafeArea(
        child: Column(
          children: [
            // Header with 3-dash menu icon
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Builder(
                    builder: (context) => IconButton(
                      icon: Icon(Icons.menu, color: Colors.white, size: 30),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                  SizedBox(width: 16),
                  Text(
                    'Blockademia',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Spacer(),
                  Text(
                    'Hi, ${widget.username}!',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                child: Center(
                  child: Container(
                    padding: EdgeInsets.all(20),
                    margin: EdgeInsets.all(16),
                    constraints: BoxConstraints(maxWidth: 400),
                    decoration: BoxDecoration(
                      color: Color(0xFFF5E6D3),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black26, blurRadius: 10),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'PAANO MAGLARO:',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF5D4037),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 16),
                        Text(
                          '• Mag-type ng maraming salitang Tagalog hanggat maaari\n• May 5 minuto kang oras\n• Bawat tamang salita ay may puntos\n• Mas mahabang salita, mas malaking puntos!\n• Iwasan ang maling spelling',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF5D4037),
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 20),
                        Text(
                          'Oras: 5 Minuto',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF8B5A2B),
                          ),
                        ),
                        SizedBox(height: 16),

                        // RULES BUTTON
                        Container(
                          width: double.infinity,
                          constraints: BoxConstraints(maxWidth: 250),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            gradient: LinearGradient(
                              colors: [Color(0xFFC62828), Color(0xFFD32F2F)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.4),
                                blurRadius: 10,
                                spreadRadius: 1,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _navigateToRules,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: Text(
                              'MGA PATAKARAN',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 16),

                        // HYPE BUTTON
                        Container(
                          width: double.infinity, // USE FULL WIDTH
                          constraints:
                              BoxConstraints(maxWidth: 280), // BUT LIMIT MAX
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              colors: [Color(0xFF8B5A2B), Color(0xFFD2691E)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withOpacity(0.4),
                                blurRadius: 20,
                                spreadRadius: 2,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _navigateToGameModeSelection,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: EdgeInsets.symmetric(
                                horizontal: 30, // REDUCED PADDING
                                vertical: 18, // REDUCED PADDING
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: Text(
                              'TAYO AT MAGLARO!!',
                              style: TextStyle(
                                fontSize: 20, // SMALLER FONT
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    blurRadius: 10,
                                    color: Colors.black38,
                                    offset: Offset(2, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    return Drawer(
      backgroundColor: Color(0xFFF5E6D3),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header with small logo
          DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF8B5A2B)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset('assets/Logo.png', width: 50, height: 50),
                SizedBox(height: 10),
                Text(
                  'Blockademia',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Name: ${widget.username}',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
                Text(
                  'UID: ${widget.uid}',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                // Show admin badge if admin
                if (_isAdmin)
                  Container(
                    margin: EdgeInsets.only(top: 5),
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'ADMIN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Stats
          ListTile(
            leading: Icon(Icons.leaderboard),
            title: Text('Games Played: ${_userStats['gamesPlayed']}'),
          ),
          ListTile(
            leading: Icon(Icons.star),
            title: Text('Personal Best: ${_userStats['highScore']} words'),
          ),

          Divider(),

          // Settings
          ListTile(
            leading: Icon(Icons.music_note),
            title: Text('Music'),
            trailing: Switch(
              value: _audioService.isMusicEnabled,
              onChanged: _toggleMusic,
            ),
          ),
          ListTile(
            leading: Icon(Icons.volume_up),
            title: Text('Sound'),
            trailing: Switch(
              value: _audioService.isSoundEnabled,
              onChanged: _toggleSound,
            ),
          ),

          Divider(),

          // ADMIN ONLY SECTION
          if (_isAdmin) ...[
            ListTile(
              leading: Icon(Icons.preview, color: Colors.purple),
              title: Text(
                'Preview Data',
                style: TextStyle(color: Colors.purple),
              ),
              onTap: _showPreviewData,
            ),
            ListTile(
              leading: Icon(Icons.analytics, color: Colors.purple),
              title: Text(
                'Survey Statistics',
                style: TextStyle(color: Colors.purple),
              ),
              onTap: _showSurveyStats,
            ),
            ListTile(
              leading: Icon(Icons.picture_as_pdf, color: Colors.purple),
              title: Text(
                'Export PDF Report',
                style: TextStyle(color: Colors.purple),
              ),
              onTap: _generatePdfReport,
            ),
            Divider(),
          ],

          // Logout Button
          ListTile(
            leading: Icon(Icons.logout, color: Colors.blue),
            title: Text('Logout', style: TextStyle(color: Colors.blue)),
            onTap: _logout,
          ),

          Divider(),

          if (!UserService.isPredefinedAdminAccount(widget.uid)) ...[
            Divider(),
            ListTile(
              leading: Icon(Icons.delete, color: Colors.red),
              title:
                  Text('Delete Account', style: TextStyle(color: Colors.red)),
              onTap: _deleteAccount,
            ),
          ],
          ListTile(
            leading: Icon(Icons.report_problem),
            title: Text('Report a Problem'),
            onTap: () {
              _audioService.playSound('click');
            },
          ),
        ],
      ),
    );
  }
}

class GameModeSelectionDialog extends StatefulWidget {
  final Function(GameMode, int) onModeSelected;

  const GameModeSelectionDialog({super.key, required this.onModeSelected});

  @override
  State<GameModeSelectionDialog> createState() =>
      _GameModeSelectionDialogState();
}

class _GameModeSelectionDialogState extends State<GameModeSelectionDialog> {
  GameMode _selectedMode = GameMode.checkpoint;
  int _selectedTime = 3;

  void _startGame() {
    Navigator.of(context).pop();
    widget.onModeSelected(_selectedMode, _selectedTime);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Color(0xFFF5E6D3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PUMILI NG MODE',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF5D4037),
              ),
            ),
            SizedBox(height: 20),

            // Game Mode Selection
            Row(
              children: [
                Expanded(
                  child: _ModeOption(
                    title: 'CHECKPOINT MODE',
                    description: '1-5 minuto',
                    isSelected: _selectedMode == GameMode.checkpoint,
                    onTap: () {
                      setState(() {
                        _selectedMode = GameMode.checkpoint;
                        _selectedTime = 3;
                      });
                    },
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _ModeOption(
                    title: 'INDIVIDUAL MODE',
                    description: '1-2 minuto',
                    isSelected: _selectedMode == GameMode.individual,
                    onTap: () {
                      setState(() {
                        _selectedMode = GameMode.individual;
                        _selectedTime = 1;
                      });
                    },
                  ),
                ),
              ],
            ),

            SizedBox(height: 20),

            // Time Selection
            Text(
              'PUMILI NG ORAS:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF5D4037),
              ),
            ),
            SizedBox(height: 10),

            Wrap(spacing: 8, children: _buildTimeOptions()),

            SizedBox(height: 30),

            // Start Button
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: LinearGradient(
                  colors: [Color(0xFF8B5A2B), Color(0xFFD2691E)],
                ),
              ),
              child: ElevatedButton(
                onPressed: _startGame,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  'MAGSIMULA!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTimeOptions() {
    final maxTime = _selectedMode == GameMode.checkpoint ? 5 : 2;
    final List<int> times = List.generate(maxTime, (index) => index + 1);

    return times.map((time) {
      final isSelected = _selectedTime == time;
      return ChoiceChip(
        label: Text(
          '$time min',
          style: TextStyle(
            color: isSelected ? Colors.white : Color(0xFF5D4037),
            fontWeight: FontWeight.bold,
          ),
        ),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedTime = time;
          });
        },
        backgroundColor: Color(0xFFE8D5C4),
        selectedColor: Color(0xFF8B5A2B),
      );
    }).toList();
  }
}

class _ModeOption extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeOption({
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Color(0xFF8B5A2B) : Color(0xFFE8D5C4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Color(0xFFD2691E) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Color(0xFF5D4037),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                color: isSelected ? Colors.white70 : Color(0xFF8B5A2B),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
