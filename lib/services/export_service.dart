import 'dart:convert';
import 'dart:io';
import 'package:cross_file/cross_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/audit_models.dart';

class ExportService {
  static String _latinSafe(String input) {
    return input.replaceAll(RegExp(r'[^\x00-\xFF]'), '');
  }

  static Future<void> exportAuditPdf(AuditRecord audit) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Relatório Auditoria 5S',
                  style: pw.TextStyle(
                      fontSize: 20, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(formatDateBr(audit.createdAt)),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(_latinSafe('Área: ${audit.area}')),
          pw.Text(_latinSafe(
              'Modo: ${audit.mode.label} | Auditor: ${audit.auditor}')),
          pw.Text(
            _latinSafe(
              'Conformidade Geral: ${audit.overallPercent.toStringAsFixed(0)}% (${audit.statusLabel})',
            ),
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Resumo por Senso / Critério',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Critério', 'Conformidade'],
            data: audit.categories
                .map((c) => [
                      _latinSafe('${c.code} - ${c.name}'),
                      '${audit.categoryPercent(c.id).toStringAsFixed(0)}%',
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Perguntas Avaliadas',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Pergunta', 'Resposta', 'Problema / Ação'],
            data: audit.answers
                .map((a) {
                  final details = [
                    if (a.problemDescription.isNotEmpty)
                      'Prob: ${a.problemDescription}',
                    if (a.chosenAction.isNotEmpty) 'Ação: ${a.chosenAction}',
                    if (a.observation.isNotEmpty) 'Obs: ${a.observation}',
                  ].join(' | ');
                  return [
                    _latinSafe(a.questionText),
                    _latinSafe(a.compliance.label),
                    _latinSafe(details.isEmpty ? '-' : details),
                  ];
                })
                .toList(),
          ),
          if (audit.itemRecords.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Registros e Ações por Senso',
              style:
                  pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: ['Senso', 'Identificação', 'Decisão / Prazo'],
              data: audit.itemRecords
                  .map((r) => [
                        _latinSafe(r.senseName),
                        _latinSafe(r.itemIdentified),
                        _latinSafe(
                            '${r.decision} (${formatDateBr(r.deadlineDate)})'),
                      ])
                  .toList(),
            ),
          ],
          if (audit.analysis != null) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Análise Inteligente',
              style:
                  pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(_latinSafe(audit.analysis!.diagnosis)),
            pw.SizedBox(height: 6),
            pw.Text(
                _latinSafe('Prioridade: ${audit.analysis!.priorityOrder}')),
          ],
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/auditoria_5s_${audit.id}.pdf');
    await file.writeAsBytes(await doc.save());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Relatório Auditoria 5S - ${audit.area}',
      ),
    );
  }

  static Future<void> exportAuditExcelCsv(AuditRecord audit) async {
    final sb = StringBuffer();
    sb.writeln('Área;Modo;Data;Auditor;Conformidade Geral');
    sb.writeln(
        '${audit.area};${audit.mode.label};${formatDateBr(audit.createdAt)};${audit.auditor};${audit.overallPercent.toStringAsFixed(0)}%');
    sb.writeln('');
    sb.writeln('Critério;Pergunta;Resposta;Problema;Ação Escolhida;Observação');
    for (final a in audit.answers) {
      final cat = audit.categories.firstWhere((c) => c.id == a.categoryId);
      final prob =
          a.problemDescription.replaceAll(';', ',').replaceAll('\n', ' ');
      final act = a.chosenAction.replaceAll(';', ',').replaceAll('\n', ' ');
      final obs = a.observation.replaceAll(';', ',').replaceAll('\n', ' ');
      sb.writeln(
          '${cat.code} - ${cat.name};${a.questionText};${a.compliance.label};$prob;$act;$obs');
    }

    if (audit.itemRecords.isNotEmpty) {
      sb.writeln('');
      sb.writeln('Senso;Item Identificado;Ações Escolhidas;Decisão;Execução;Prazo');
      for (final r in audit.itemRecords) {
        sb.writeln(
            '${r.senseName};${r.itemIdentified};${r.allChosenActions.join(", ")};${r.decision};${r.execution};${formatDateBr(r.deadlineDate)}');
      }
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/auditoria_5s_${audit.id}.csv');
    final bytes = [0xEF, 0xBB, 0xBF, ...utf8.encode(sb.toString())];
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Planilha Auditoria 5S - ${audit.area}',
      ),
    );
  }
}
