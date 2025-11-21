import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'user_service.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'survey_service.dart';
import 'game_home.dart';

class GamePage extends StatefulWidget {
  final String username;
  final GameMode gameMode;
  final int selectedTime;
  final String uid;

  const GamePage({
    super.key,
    required this.username,
    required this.gameMode,
    required this.selectedTime,
    required this.uid,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

enum GameMode { checkpoint, individual }

class LetterBlock {
  final String letter;
  final int setNumber;
  final String color;

  LetterBlock(this.letter, this.setNumber, this.color);

  String get assetPath {
    final colorFolder = _getColorFolder();
    return 'assets/Words/${colorFolder}_Letters/Letter_Blocks_01_Set_${setNumber}_${letter}_512x512.png';
  }

  String _getColorFolder() {
    switch (setNumber) {
      case 1:
        return 'Normal';
      case 2:
        return 'Yellow';
      case 3:
        return 'Green';
      case 4:
        return 'Blue';
      default:
        return 'Normal';
    }
  }
}

class TagalogDictionary {
  static final Set<String> _words = {};
  static bool isLoaded = false;

  static Future<void> loadDictionary() async {
    try {
      final data = await rootBundle.loadString('assets/dictionary/tl_full.txt');
      final lines = data.split('\n');

      _words.clear();
      for (String line in lines) {
        final trimmedLine = line.trim();
        if (trimmedLine.isEmpty) continue;

        final parts = trimmedLine.split(' ');
        if (parts.isNotEmpty) {
          final word = parts[0].trim().toLowerCase();
          if (word.isNotEmpty) {
            _words.add(word);
          }
        }
      }

      isLoaded = true;
      print('✅ Dictionary loaded: ${_words.length} words');
    } catch (e) {
      print('❌ Dictionary loading error: $e');
    }
  }

  static bool isValidWord(String word) {
    if (!isLoaded) {
      print('⚠️ Dictionary not loaded yet!');
      return false;
    }
    return _words.contains(word.toLowerCase());
  }

  static int getWordCount() {
    return _words.length;
  }
}

class _GamePageState extends State<GamePage> with TickerProviderStateMixin {
  int _timeLeft = 0;
  int _score = 0;
  int _consecutiveValidWords = 0;
  List<LetterBlock> _currentWord = [];
  List<LetterBlock> _availableLetters = [];
  List<bool> _usedLetters = [];
  bool _isWordValid = false;
  Timer? _gameTimer;
  Timer? _slowTimeTimer;
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  double _timeSlowFactor = 1.0;
  int _slowTimeRemaining = 0;

  late AnimationController _floatingTextController;
  late Animation<Offset> _floatingTextAnimation;
  String _floatingText = '';
  String _floatingSubtext = '';
  Color _floatingTextColor = Colors.white;

  late int _basePointsPerLetter;
  late int _initialTime;

  bool _hasShownSurvey = false;

  final Map<String, int> _vowels = {'A': 5, 'E': 5, 'I': 4, 'O': 4, 'U': 3};
  final Map<String, int> _consonants = {
    'N': 6,
    'G': 6,
    'K': 6,
    'T': 6,
    'S': 6,
    'L': 5,
    'R': 5,
    'M': 5,
    'P': 4,
    'B': 4,
    'D': 4,
    'H': 3,
    'W': 3,
    'Y': 3,
  };

  final double _yellowProbability = 0.15;
  final double _greenProbability = 0.05;
  final double _blueProbability = 0.10;

  final Map<int, int> _checkpointBasePoints = {
    1: 100,
    2: 80,
    3: 60,
    4: 40,
    5: 20,
  };

  final Map<int, int> _individualTimeBonuses = {
    3: 3,
    4: 5,
    5: 7,
    6: 10,
    7: 15,
    8: 20,
    9: 25,
    10: 30,
  };

  @override
  void initState() {
    super.initState();
    _setupGameSettings();
    _setupAnimations();
    _initializeGame();
  }

  void _initializeGame() async {
    await TagalogDictionary.loadDictionary();
    _startGame();
  }

  void _setupGameSettings() {
    _initialTime = widget.selectedTime * 60;

    if (widget.gameMode == GameMode.checkpoint) {
      _basePointsPerLetter = _checkpointBasePoints[widget.selectedTime] ?? 50;
    } else {
      _basePointsPerLetter = 50;
    }

    _timeLeft = _initialTime;

    print('🎮 Game Mode: ${widget.gameMode}');
    print('⏰ Time: ${widget.selectedTime} minutes');
    print('💰 Base Points: $_basePointsPerLetter per letter');
  }

  void _setupAnimations() {
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _floatingTextController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _floatingTextAnimation = Tween<Offset>(
      begin: const Offset(0, 0),
      end: const Offset(0, -0.5),
    ).animate(
      CurvedAnimation(
        parent: _floatingTextController,
        curve: Curves.easeOut,
      ),
    );
  }

  void _showFloatingText(String mainText, String subtext, Color color) {
    setState(() {
      _floatingText = mainText;
      _floatingSubtext = subtext;
      _floatingTextColor = color;
    });

    _floatingTextController.forward().then((_) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          _floatingTextController.reverse();
        }
      });
    });
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _slowTimeTimer?.cancel();
    _glowController.dispose();
    _floatingTextController.dispose();
    super.dispose();
  }

  void _startGame() {
    _generateLetters();
    _startTimer();
  }

  void _startTimer() {
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() {
          _timeLeft -= _timeSlowFactor.round();
          if (_timeLeft < 0) _timeLeft = 0;
        });

        if (_slowTimeRemaining > 0) {
          _slowTimeRemaining--;
          if (_slowTimeRemaining <= 0) {
            _timeSlowFactor = 1.0;
          }
        }

        if (_timeLeft == 10) _playSound('timetick10sec');
      } else {
        _endGame();
      }
    });
  }

  void _generateLetters() {
    List<LetterBlock> allLetters = [];

    _vowels.forEach((letter, frequency) {
      for (int i = 0; i < frequency; i++) {
        allLetters.add(_createLetterWithProbability(letter));
      }
    });

    _consonants.forEach((letter, frequency) {
      for (int i = 0; i < frequency; i++) {
        allLetters.add(_createLetterWithProbability(letter));
      }
    });

    allLetters.shuffle();
    _availableLetters = allLetters.take(16).toList();
    _usedLetters = List.generate(_availableLetters.length, (index) => false);

    _balanceVowelsAndConsonants();

    print('🎲 Generated letters:');
    for (var block in _availableLetters) {
      print('   ${block.letter} (${block.color})');
    }
  }

  LetterBlock _createLetterWithProbability(String letter) {
    final random = Random().nextDouble();

    if (random < _greenProbability) {
      return LetterBlock(letter, 3, 'Green');
    } else if (random < _greenProbability + _blueProbability) {
      return LetterBlock(letter, 4, 'Blue');
    } else if (random <
        _greenProbability + _blueProbability + _yellowProbability) {
      return LetterBlock(letter, 2, 'Yellow');
    } else {
      return LetterBlock(letter, 1, 'Normal');
    }
  }

  void _balanceVowelsAndConsonants() {
    final currentVowels = _availableLetters
        .where((block) => 'AEIOU'.contains(block.letter))
        .length;
    final targetVowels = 5;

    if (currentVowels < targetVowels) {
      final consonants = _availableLetters
          .where((block) => !'AEIOU'.contains(block.letter))
          .toList();
      final vowelsNeeded = targetVowels - currentVowels;
      for (int i = 0; i < vowelsNeeded && i < consonants.length; i++) {
        final index = _availableLetters.indexOf(consonants[i]);
        _availableLetters[index] = LetterBlock('AEIOU'[i % 5], 1, 'Normal');
      }
    } else if (currentVowels > targetVowels) {
      final vowels = _availableLetters
          .where((block) => 'AEIOU'.contains(block.letter))
          .toList();
      final consonantsNeeded = currentVowels - targetVowels;
      final consonantList = _consonants.keys.toList();
      for (int i = 0; i < consonantsNeeded && i < vowels.length; i++) {
        final index = _availableLetters.indexOf(vowels[i]);
        _availableLetters[index] = LetterBlock(
          consonantList[i % consonantList.length],
          1,
          'Normal',
        );
      }
    }
  }

  void _onLetterTap(int index) async {
    if (_usedLetters[index]) {
      return;
    }

    final letterBlock = _availableLetters[index];
    print('🎯 Tapped: ${letterBlock.letter} (${letterBlock.color})');

    await _playSound('click');

    setState(() {
      _currentWord.add(letterBlock);
      _usedLetters[index] = true;
      _checkWordValidity();
    });
  }

  void _checkWordValidity() {
    final word =
        _currentWord.map((block) => block.letter).join('').toLowerCase();
    final isValid =
        _currentWord.length >= 2 && TagalogDictionary.isValidWord(word);

    setState(() {
      _isWordValid = isValid;
    });
  }

  void _onSubmit() async {
    if (!_isWordValid) {
      _consecutiveValidWords = 0;
      return;
    }

    final word = _currentWord.map((block) => block.letter).join('');
    final wordScore = _calculateWordScore();
    final timeBonus = _calculateTimeBonus();
    final specialEffects = _processSpecialLetters();

    print('✅ Submitting: "$word" | Score: $wordScore | Time bonus: $timeBonus');

    await _playSound('submit');
    await _playSound('correctinput');

    _replaceUsedLetters();

    setState(() {
      _score += wordScore;
      _timeLeft += timeBonus;
      _currentWord.clear();
      _isWordValid = false;
      _consecutiveValidWords++;
    });

    _showFloatingText(
      '+$wordScore Points',
      timeBonus > 0 ? '+$timeBonus Seconds' : '',
      Colors.amber,
    );

    if (specialEffects['greenReset']) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _showFloatingText('🔄 Board Reset!', '', Colors.lightGreen);
      });
    }

    if (specialEffects['timeSlow']) {
      Future.delayed(const Duration(milliseconds: 600), () {
        _showFloatingText(
          '🐌 Time Slowed!',
          '${specialEffects['blueCount'] * 5}s',
          Colors.lightBlue,
        );
      });
    }

    if (_consecutiveValidWords >= 2) {
      Future.delayed(const Duration(milliseconds: 900), () {
        _showFloatingText(
          '🔥 Combo!',
          'x$_consecutiveValidWords',
          Colors.orange,
        );
      });
    }
  }

  int _calculateWordScore() {
    int baseScore = 0;

    for (var block in _currentWord) {
      switch (block.setNumber) {
        case 2:
          baseScore += _basePointsPerLetter + 50;
          break;
        default:
          baseScore += _basePointsPerLetter;
      }
    }

    if (_consecutiveValidWords >= 2 && _currentWord.length >= 4) {
      double comboMultiplier = 1.0 + (_consecutiveValidWords * 0.1);
      baseScore = (baseScore * comboMultiplier).round();
    }

    return baseScore;
  }

  int _calculateTimeBonus() {
    final wordLength = _currentWord.length;

    if (widget.gameMode == GameMode.checkpoint) {
      int checkpoints = _score ~/ 1000;
      return 10 + (checkpoints * 2);
    } else {
      return _individualTimeBonuses[wordLength] ?? 0;
    }
  }

  Map<String, dynamic> _processSpecialLetters() {
    int greenBlocks = 0;
    int blueBlocks = 0;

    for (var block in _currentWord) {
      switch (block.setNumber) {
        case 3:
          greenBlocks++;
          break;
        case 4:
          blueBlocks++;
          break;
      }
    }

    Map<String, dynamic> effects = {
      'greenReset': greenBlocks > 0,
      'timeSlow': blueBlocks > 0,
      'blueCount': blueBlocks,
    };

    if (greenBlocks > 0) {
      _replaceAllLettersPreserveSpecial();
    }

    if (blueBlocks > 0) {
      _slowTimeRemaining += blueBlocks * 5;
      _timeSlowFactor = 0.7;
    }

    return effects;
  }

  void _replaceAllLettersPreserveSpecial() {
    List<int> specialBlockIndices = [];
    List<LetterBlock> specialBlocks = [];

    for (int i = 0; i < _availableLetters.length; i++) {
      // Only preserve blue letters (setNumber 4), NOT green letters (setNumber 3)
      if (_availableLetters[i].setNumber == 4) {
        specialBlockIndices.add(i);
        specialBlocks.add(_availableLetters[i]);
      }
    }

    List<LetterBlock> allLetters = [];
    _vowels.forEach((letter, frequency) {
      for (int i = 0; i < frequency; i++) {
        allLetters.add(LetterBlock(letter, 1, 'Normal'));
      }
    });
    _consonants.forEach((letter, frequency) {
      for (int i = 0; i < frequency; i++) {
        allLetters.add(LetterBlock(letter, 1, 'Normal'));
      }
    });

    allLetters.shuffle();

    for (int i = 0; i < _availableLetters.length; i++) {
      _availableLetters[i] = allLetters[i % allLetters.length];
      _usedLetters[i] = false;
    }

    // Only preserve blue letters, green letters are consumed
    for (int i = 0; i < specialBlockIndices.length; i++) {
      if (i < specialBlocks.length) {
        _availableLetters[specialBlockIndices[i]] = specialBlocks[i];
      }
    }

    _balanceVowelsAndConsonants();
  }

  void _replaceUsedLetters() {
    List<LetterBlock> allLetters = [];

    _vowels.forEach((letter, frequency) {
      for (int i = 0; i < frequency; i++) {
        allLetters.add(_createLetterWithProbability(letter));
      }
    });

    _consonants.forEach((letter, frequency) {
      for (int i = 0; i < frequency; i++) {
        allLetters.add(_createLetterWithProbability(letter));
      }
    });

    allLetters.shuffle();

    for (int i = 0; i < _usedLetters.length; i++) {
      if (_usedLetters[i]) {
        // Green letters are one-time use only
        _availableLetters[i] = allLetters.removeAt(0);
        _usedLetters[i] = false;
      }
    }

    _balanceVowelsAndConsonants();
  }

  void _onClear() {
    _consecutiveValidWords = 0;
    setState(() {
      _currentWord.clear();
      _isWordValid = false;
      for (int i = 0; i < _usedLetters.length; i++) {
        _usedLetters[i] = false;
      }
    });
  }

  void _endGame() {
    _gameTimer?.cancel();
    _slowTimeTimer?.cancel();
    _playSound('gameover');

    UserService.updateStats(widget.uid, _score);

    // Check if we should show survey (after 2-3 games)
    _checkAndShowSurvey();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF8B5A2B),
        title: Text(
          'Tapos na ang Laro!',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Iyong iskor: $_score',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 10),
            Text(
              'Mode: ${widget.gameMode == GameMode.checkpoint ? "Checkpoint" : "Individual"}',
              style: TextStyle(color: Colors.white70),
            ),
            Text(
              'Oras: ${widget.selectedTime} minuto',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK', style: TextStyle(color: Colors.amber)),
          ),
        ],
      ),
    );
  }

  // Add this method to check and show survey
  void _checkAndShowSurvey() async {
    if (_hasShownSurvey) return;

    try {
      final stats = await UserService.getUserStats(widget.uid);
      final gamesPlayed = stats?['gamesPlayed'] ?? 0;

      // Check if user has played 2-3 games and hasn't submitted survey yet
      if (gamesPlayed >= 2 && gamesPlayed <= 3) {
        final hasSubmitted = await SurveyService.hasUserSubmittedSurvey(
          widget.uid,
        );

        if (!hasSubmitted) {
          _hasShownSurvey = true;
          // Show survey after a short delay
          Future.delayed(const Duration(milliseconds: 1500), () {
            _showSurveyDialog();
          });
        }
      }
    } catch (e) {
      print('❌ Error checking survey: $e');
    }
  }

  // Add this method to show the survey dialog
  void _showSurveyDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFFF5E6D3),
        title: Text(
          'Maikling Survey',
          style: TextStyle(
            color: const Color(0xFF5D4037),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Nakatulong ba ang app na ito sa iyong pag-aaral ng Tagalog grammar at word structure?',
              style: TextStyle(color: const Color(0xFF5D4037), fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              'Is this app effective in helping on Tagalog grammar and word structure?',
              style: TextStyle(
                color: const Color(0xFF8B5A2B),
                fontSize: 14,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _submitSurveyResponse(false);
            },
            child: Text(
              'HINDI',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _submitSurveyResponse(true);
            },
            child: Text(
              'OO',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Add this method to submit survey response
  void _submitSurveyResponse(bool isEffective) async {
    await SurveyService.submitSurveyResponse(
      uid: widget.uid,
      username: widget.username,
      isEffective: isEffective,
    );

    // Show thank you message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Salamat sa iyong feedback!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _exitToHome() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFFF5E6D3),
        title: Text(
          'Exit Game?',
          style: TextStyle(
            color: Color(0xFF5D4037),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to exit? Your current score ($_score) will be saved.',
          style: TextStyle(color: Color(0xFF5D4037)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('CANCEL', style: TextStyle(color: Color(0xFF8B5A2B))),
          ),
          TextButton(
            onPressed: () {
              _gameTimer?.cancel();
              _slowTimeTimer?.cancel();

              // SAVE SCORE BEFORE EXITING
              if (_score > 0) {
                UserService.updateStats(widget.uid, _score);
                print('💾 Game exited early - Score saved: $_score');
              }

              // Close the dialog first
              Navigator.of(context).pop();

              // Then navigate back to GameHomePage
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => GameHomePage(
                    username: widget.username,
                    uid: widget.uid,
                    userDocId: '', // You need to pass this from GameHomePage
                    firebaseAuthUid: widget.uid,
                  ),
                ),
                (route) => false,
              );
            },
            child: Text(
              'EXIT & SAVE',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _playSound(String sound) async {
    // Simple sound implementation - you can replace this with your audio service
    // For now, this will prevent the audio-related compilation errors
    print('🔊 Playing sound: $sound');
    // Add your audio playback logic here
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/Background.jpg', fit: BoxFit.cover),
          SafeArea(
            child: Column(
              children: [
                // Header with Back Button
                Container(
                  padding: const EdgeInsets.all(6.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Back Button
                          GestureDetector(
                            onTap: _exitToHome,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5A2B).withOpacity(0.8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.arrow_back,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'BACK',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5A2B).withOpacity(0.8),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${widget.gameMode == GameMode.checkpoint ? "Checkpoint" : "Individual"}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5A2B).withOpacity(0.8),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${widget.selectedTime} min',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5A2B).withOpacity(0.8),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _formatTime(_timeLeft),
                              style: TextStyle(
                                color: _timeSlowFactor < 1.0
                                    ? Colors.lightBlue
                                    : Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5A2B).withOpacity(0.8),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$_score',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_timeSlowFactor < 1.0)
                        const Padding(
                          padding: EdgeInsets.only(top: 2.0),
                          child: Text(
                            '🐌 Time Slowed!',
                            style: TextStyle(
                              color: Colors.lightBlue,
                              fontSize: 8,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Current Word Display
                Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: _currentWord.map((letterBlock) {
                          double size = 35.0;
                          if (_currentWord.length > 4) size = 30.0;
                          if (_currentWord.length > 6) size = 25.0;
                          if (_currentWord.length > 8) size = 20.0;
                          if (_currentWord.length > 10) size = 18.0;

                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            child: Image.asset(
                              letterBlock.assetPath,
                              width: size,
                              height: size,
                              fit: BoxFit.contain,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),

                // Floating Text Animation
                Container(
                  height: 40,
                  child: Stack(
                    children: [
                      if (_floatingTextController.status ==
                          AnimationStatus.forward)
                        Align(
                          alignment: Alignment.topCenter,
                          child: SlideTransition(
                            position: _floatingTextAnimation,
                            child: Opacity(
                              opacity: _floatingTextController.value,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _floatingText,
                                      style: TextStyle(
                                        color: _floatingTextColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (_floatingSubtext.isNotEmpty)
                                      Text(
                                        _floatingSubtext,
                                        style: TextStyle(
                                          color: _floatingTextColor.withOpacity(
                                            0.8,
                                          ),
                                          fontSize: 10,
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

                // Submit Button
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 16,
                  ),
                  child: AnimatedBuilder(
                    animation: _glowAnimation,
                    builder: (context, child) {
                      return GestureDetector(
                        onTap: _isWordValid ? _onSubmit : null,
                        child: Container(
                          width: double.infinity,
                          height: 45,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _isWordValid
                                ? Colors.green
                                : Colors.grey.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: _isWordValid
                                ? [
                                    BoxShadow(
                                      color: Colors.green.withOpacity(0.6),
                                      blurRadius: 10 * _glowAnimation.value,
                                      spreadRadius: 2 * _glowAnimation.value,
                                    ),
                                  ]
                                : [],
                          ),
                          child: const Center(
                            child: Text(
                              'ISUMITE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Clear Button
                Container(
                  padding: const EdgeInsets.only(
                    bottom: 8,
                    left: 16,
                    right: 16,
                  ),
                  child: GestureDetector(
                    onTap: _onClear,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5A2B).withOpacity(0.8),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Text(
                        'CLEAR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),

                // Letter Pool
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 2.0,
                        mainAxisSpacing: 2.0,
                      ),
                      itemCount: _availableLetters.length,
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: () => _onLetterTap(index),
                          child: Container(
                            child: Center(
                              child: Image.asset(
                                _availableLetters[index].assetPath,
                                width: 32,
                                height: 32,
                                color: _usedLetters[index] ? Colors.grey : null,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
