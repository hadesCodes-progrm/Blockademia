import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'survey_service.dart';

class PdfReportService {
  static Future<File> generateSurveyReport() async {
    final stats = await SurveyService.getSurveyStats();

    final pdf = pw.Document();

    // Get current date for filename
    final now = DateTime.now();
    final formattedDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Center(
                child: pw.Text(
                  'Blockademia Survey Statistics',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  'Report Date: $formattedDate',
                  style: pw.TextStyle(fontSize: 12),
                ),
              ),
              pw.SizedBox(height: 20),

              // Summary Statistics
              pw.Container(
                width: double.infinity,
                padding: pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 1),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Survey Summary',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Total Responses: ${stats['total']}'),
                            pw.Text(
                              'Yes Responses: ${stats['yesCount']} (${stats['yesPercentage']}%)',
                            ),
                            pw.Text(
                              'No Responses: ${stats['noCount']} (${stats['noPercentage']}%)',
                            ),
                          ],
                        ),
                        _buildPieChart(stats),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 20),

              // Detailed Responses Table
              pw.Text(
                'Detailed Responses',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              _buildResponsesTable(stats['allResponses']),
            ],
          );
        },
      ),
    );

    // Save PDF to device
    final output = await getTemporaryDirectory();
    final file = File(
      '${output.path}/Blockademia_Statistics_$formattedDate.pdf',
    );
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  static pw.Widget _buildPieChart(Map<String, dynamic> stats) {
    final yesCount = stats['yesCount'] ?? 0;
    final noCount = stats['noCount'] ?? 0;

    return pw.Container(
      width: 150,
      height: 150,
      child: pw.Stack(
        children: [
          // Pie chart using simple circles (since we can't draw actual pie slices easily)
          pw.Center(
            child: pw.Container(
              width: 120,
              height: 120,
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                color: PdfColors.grey300,
              ),
            ),
          ),
          // Yes portion (green)
          if (yesCount > 0)
            pw.Transform.rotate(
              angle: 0,
              child: pw.Container(
                width: 120,
                height: 120,
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  color: PdfColors.green,
                ),
                child: pw.Center(
                  child: pw.Text(
                    '${stats['yesPercentage']}%',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          // Legend
          pw.Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: pw.Column(
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Container(width: 10, height: 10, color: PdfColors.green),
                    pw.SizedBox(width: 5),
                    pw.Text('Yes', style: pw.TextStyle(fontSize: 8)),
                    pw.SizedBox(width: 10),
                    pw.Container(width: 10, height: 10, color: PdfColors.red),
                    pw.SizedBox(width: 5),
                    pw.Text('No', style: pw.TextStyle(fontSize: 8)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildResponsesTable(List<dynamic> responses) {
    if (responses.isEmpty) {
      return pw.Text('No responses available');
    }

    return pw.Table(
      border: pw.TableBorder.all(),
      columnWidths: {
        0: pw.FlexColumnWidth(2),
        1: pw.FlexColumnWidth(3),
        2: pw.FlexColumnWidth(1),
      },
      children: [
        // Header row
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            pw.Padding(
              padding: pw.EdgeInsets.all(8),
              child: pw.Text(
                'Username',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Padding(
              padding: pw.EdgeInsets.all(8),
              child: pw.Text(
                'UID',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Padding(
              padding: pw.EdgeInsets.all(8),
              child: pw.Text(
                'Answer',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ),
          ],
        ),
        // Data rows
        for (var response in responses)
          pw.TableRow(
            children: [
              pw.Padding(
                padding: pw.EdgeInsets.all(8),
                child: pw.Text(response['username'] ?? 'Unknown'),
              ),
              pw.Padding(
                padding: pw.EdgeInsets.all(8),
                child: pw.Text(
                  response['uid'],
                  style: pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.Padding(
                padding: pw.EdgeInsets.all(8),
                child: pw.Text(
                  response['answer'],
                  style: pw.TextStyle(
                    color: response['answer'] == 'Y'
                        ? PdfColors.green
                        : PdfColors.red,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  static Future<void> openGeneratedPdf() async {
    try {
      final file = await generateSurveyReport();
      await OpenFilex.open(file.path);
    } catch (e) {
      print('Error generating PDF: $e');
      throw Exception('Failed to generate PDF report');
    }
  }
}
