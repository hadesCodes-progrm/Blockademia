import 'package:flutter/material.dart';

class RuleInstructionPage extends StatelessWidget {
  const RuleInstructionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF2E1E0F),
      appBar: AppBar(
        backgroundColor: Color(0xFF8B5A2B),
        title: Text(
          'MGA PATAKARAN NG LARO',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // BASIC RULES
            _buildSection(
              title: 'PANGUNAHING PAMANTAYAN',
              children: [
                '• Mag-type ng maraming salitang Tagalog hanggat maaari',
                '• Bawat tamang salita ay may puntos',
                '• Mas mahabang salita, mas malaking puntos!',
                '• Iwasan ang maling spelling',
                '• Kailangan matapos ang oras para mabilang ang iyong iskor!',
              ],
            ),

            SizedBox(height: 30),

            // SCORING SYSTEM
            _buildSection(
              title: 'PAGKUKUWENTA NG PUNTOS',
              children: [
                '**CHECKPOINT MODE:**',
                '• 1 minuto: 100 puntos bawat letra',
                '• 2 minuto: 80 puntos bawat letra',
                '• 3 minuto: 60 puntos bawat letra',
                '• 4 minuto: 40 puntos bawat letra',
                '• 5 minuto: 20 puntos bawat letra',
                '',
                '**INDIVIDUAL MODE:**',
                '• 50 puntos bawat letra',
                '• Dagdag na oras batay sa haba ng salita:',
                '  - 3 letra: +3 segundo',
                '  - 4 letra: +5 segundo',
                '  - 5 letra: +7 segundo',
                '  - 6 letra: +10 segundo',
                '  - 7 letra: +15 segundo',
                '  - 8 letra: +20 segundo',
                '  - 9 letra: +25 segundo',
                '  - 10+ letra: +30 segundo',
              ],
            ),

            SizedBox(height: 30),

            // SPECIAL BLOCKS
            _buildSection(
              title: 'ESPESYAL NA MGA BLOCKE',
              children: [
                'Iba\'t ibang kulay ng blocke na may espesyal na kakayahan:',
              ],
            ),

            // BLOCK VISUALS AND DESCRIPTIONS
            _buildBlockVisuals(),

            SizedBox(height: 30),

            // GAME MODES EXPLANATION
            _buildSection(
              title: 'MGA URI NG LARO',
              children: [
                '**CHECKPOINT MODE:**',
                '• Pili ng oras mula 1-5 minuto',
                '• Mas maikling oras, mas mataas na puntos!',
                '• Bonus na oras batay sa iyong iskor',
                '',
                '**INDIVIDUAL MODE:**',
                '• Pili ng oras mula 1-2 minuto',
                '• Parehong puntos sa bawat letra',
                '• Dagdag na oras sa mahabang salita',
                '• Perpekto para sa mabilisang laro',
              ],
            ),

            SizedBox(height: 20),

            // IMPORTANT REMINDER
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFF8B5A2B),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'PAALALA: Kailangan mong matapos ang buong oras para mabilang ang iyong iskor!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<String> children,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFF5E6D3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF5D4037),
            ),
          ),
          SizedBox(height: 10),
          ...children.map((text) => _buildBulletPoint(text)).toList(),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    if (text.isEmpty) return SizedBox(height: 8);

    final isBold = text.contains('**');
    final cleanText = text.replaceAll('**', '');

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (text.startsWith('•'))
            Text('• ', style: TextStyle(color: Color(0xFF5D4037)))
          else
            SizedBox(width: 8),
          Expanded(
            child: Text(
              cleanText,
              style: TextStyle(
                color: Color(0xFF5D4037),
                fontSize: 14,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockVisuals() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFF5E6D3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // NORMAL BLOCK
          _buildBlockRow(
            imagePath:
                'assets/Words/Normal_Letters/Letter_Blocks_01_Set_1_B_512x512.png',
            title: 'NORMAL NA BLOCKE',
            description: 'Karaniwang blocke na may regular na puntos',
            probability: '70%',
          ),

          SizedBox(height: 16),

          // GOLD BLOCK
          _buildBlockRow(
            imagePath:
                'assets/Words/Yellow_Letters/Letter_Blocks_01_Set_2_B_512x512.png',
            title: 'GINTONG BLOCKE',
            description: 'Dagdag na +50 puntos kaysa normal na blocke',
            probability: '15%',
          ),

          SizedBox(height: 16),

          // GREEN BLOCK
          _buildBlockRow(
            imagePath:
                'assets/Words/Green_Letters/Letter_Blocks_01_Set_3_B_512x512.png',
            title: 'BERDENG BLOCKE',
            description: 'Nagre-reset ng buong board kapag isinama sa salita',
            probability: '5%',
          ),

          SizedBox(height: 16),

          // BLUE BLOCK
          _buildBlockRow(
            imagePath:
                'assets/Words/Blue_Letters/Letter_Blocks_01_Set_4_B_512x512.png',
            title: 'ASUL NA BLOCKE',
            description:
                'Nagpa-pabagal ng oras ng 30% sa loob ng 5 segundo bawat blocke',
            probability: '10%',
            extraInfo:
                'Halimbawa: 2 asul na blocke = 10 segundo na mabagal na oras',
          ),
        ],
      ),
    );
  }

  Widget _buildBlockRow({
    required String imagePath,
    required String title,
    required String description,
    required String probability,
    String? extraInfo,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Block Image
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
          child: Image.asset(imagePath, fit: BoxFit.contain),
        ),

        SizedBox(width: 12),

        // Text Content
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5D4037),
                ),
              ),
              SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(fontSize: 14, color: Color(0xFF5D4037)),
              ),
              if (extraInfo != null) ...[
                SizedBox(height: 4),
                Text(
                  extraInfo,
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8B5A2B),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              SizedBox(height: 4),
              Text(
                'Probability: $probability',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8B5A2B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
