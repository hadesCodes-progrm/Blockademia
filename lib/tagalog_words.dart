import 'package:flutter/services.dart';

class TagalogDictionary {
  static Set<String> _words = {};
  static bool _isLoaded = false;
  static bool _isLoading = false;

  static Future<void> loadDictionary() async {
    if (_isLoaded || _isLoading) return;

    _isLoading = true;
    print('📚 Loading Tagalog dictionary...');

    try {
      final String data = await rootBundle.loadString(
        'assets/dictionary/tl_full.txt',
      );
      final lines = data.split('\n');

      _words = {};

      for (String line in lines) {
        final trimmedLine = line.trim();
        if (trimmedLine.isNotEmpty) {
          // Split by space and take only the word part (before the number)
          final parts = trimmedLine.split(' ');
          if (parts.isNotEmpty) {
            final word = parts[0].trim().toLowerCase();
            if (word.isNotEmpty && word.length > 1) {
              _words.add(word);
            }
          }
        }
      }

      _isLoaded = true;
      _isLoading = false;
      print('✅ SUCCESS: Loaded ${_words.length} Tagalog words!');

      // Test some words to verify it's working
      print('🧪 DICTIONARY TEST:');
      print('   "ako" valid: ${isValidWord("ako")}');
      print('   "bahay" valid: ${isValidWord("bahay")}');
      print('   "asin" valid: ${isValidWord("asin")}');
      print('   "lait" valid: ${isValidWord("lait")}');
    } catch (e) {
      print('❌ ERROR loading dictionary: $e');
      // Fallback to basic Tagalog words
      _words = _getFallbackWords();
      _isLoaded = true;
      _isLoading = false;
      print('🔄 Using fallback dictionary with ${_words.length} words');
    }
  }

  static bool isValidWord(String word) {
    if (!_isLoaded) {
      print('⚠️ Dictionary not loaded yet for word: "$word"');
      // Allow common words even if dictionary fails
      return _getFallbackWords().contains(word.toLowerCase().trim()) &&
          word.length >= 2;
    }
    return _words.contains(word.toLowerCase().trim());
  }

  static Set<String> _getFallbackWords() {
    return {
      'ako',
      'ikaw',
      'siya',
      'kami',
      'tayo',
      'sila',
      'ito',
      'iyan',
      'oo',
      'hindi',
      'baka',
      'siguro',
      'araw',
      'gabi',
      'bahay',
      'pagkain',
      'tubig',
      'trabaho',
      'pamilya',
      'kaibigan',
      'ama',
      'ina',
      'anak',
      'lola',
      'lolo',
      'kapatid',
      'laruan',
      'libro',
      'eskwela',
      'guro',
      'estudyante',
      'kamay',
      'paa',
      'mata',
      'ilong',
      'bibig',
      'tainga',
      'punta',
      'kain',
      'tulog',
      'laro',
      'basa',
      'sulat',
      'aso',
      'pusa',
      'ibon',
      'isda',
      'bulaklak',
      'puno',
    };
  }

  static int getWordCount() => _words.length;
  static bool get isLoaded => _isLoaded;
}
