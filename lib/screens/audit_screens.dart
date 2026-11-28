import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/audit_models.dart';
import '../services/export_service.dart';
import '../widgets/five_s_widgets.dart';
import 'item_action_screens.dart';

class NewAuditScreen extends StatefulWidget {
  final AuditMode initialMode;
  final List<AuditTemplate> templates;
  final AuditTemplate initialTemplate;
  final String auditorName;

  const NewAuditScreen({
    super.key,
    required this.initialMode,
    required this.templates,
    required this.initialTemplate,
    required this.auditorName,
  });

  @override
  State<NewAuditScreen> createState() => _NewAuditScreenState();
}

class _NewAuditScreenState extends State<NewAuditScreen> {
  late AuditTemplate _template;
  late TextEditingController _areaCtrl;
  final _obsCtrl = TextEditingController();
  final _picker = ImagePicker();
  late Map<String, QuestionScore> _answers;
  final List<SenseItemRecord> _itemRecords = [];
  int _tab = 0; // 0 = Geral, 1 = Detalhes

  @override
  void initState() {
    super.initState();
    _template = widget.initialTemplate;
    _areaCtrl = TextEditingController(text: _template.areaDefault);
    _initAnswers();
  }

  @override
  void dispose() {
    _areaCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  void _initAnswers() {
    _answers = {};
    for (final cat in _template.categories) {
      for (final q in cat.questions) {
        _answers[q.id] = QuestionScore(
          questionId: q.id,
          categoryId: cat.id,
          questionText: q.text,
          score: 5,
          weight: q.weight * cat.weight,
        );
      }
    }
  }

  double _categoryAvgFive(CategoryCriteria cat) {
    final list =
        cat.questions.map((q) => _answers[q.id]?.score ?? 5).toList();
    if (list.isEmpty) return 5;
    return list.reduce((a, b) => a + b) / list.length;
  }

  Future<void> _pickPhoto(String questionId) async {
    final picked =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (picked != null && mounted) {
      setState(() {
        _answers[questionId] =
            _answers[questionId]!.copyWith(photoPath: picked.path);
      });
    }
  }

  Future<void> _openItemRegister(CategoryCriteria cat,
      {SenseItemRecord? editing}) async {
    final res = await Navigator.push<SenseItemRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => SenseItemRegisterScreen(
          category: cat,
          initialRecord: editing,
        ),
      ),
    );
    if (res != null && mounted) {
      setState(() {
        if (editing != null) {
          final idx = _itemRecords.indexWhere((e) => e.id == editing.id);
          if (idx >= 0) {
            _itemRecords[idx] = res;
          } else {
            _itemRecords.add(res);
          }
        } else {
          _itemRecords.add(res);
        }
      });
    }
  }

  void _finish() {
    final record = AuditRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      templateId: _template.id,
      templateName: _template.name,
      area: _areaCtrl.text.trim().isEmpty
          ? _template.areaDefault
          : _areaCtrl.text.trim(),
      auditor: widget.auditorName,
      mode: _template.mode,
      createdAt: DateTime.now(),
      categories: _template.categories,
      answers: _answers.values.toList(),
      itemRecords: List.from(_itemRecords),
      generalObservation: _obsCtrl.text.trim(),
    );
    Navigator.pop(context, record);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nova Auditoria')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _tab == 0 ? AppColors.blue : AppColors.card,
                  ),
                  onPressed: () => setState(() => _tab = 0),
                  child: const Text('Geral',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _tab == 1 ? AppColors.blue : AppColors.card,
                  ),
                  onPressed: () => setState(() => _tab = 1),
                  child: const Text('Detalhes',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_tab == 1) ...[
            const Text('Modelo de Checklist:',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: DropdownButton<String>(
                value: _template.id,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                items: widget.templates
                    .map((t) =>
                        DropdownMenuItem(value: t.id, child: Text(t.name)))
                    .toList(),
                onChanged: (id) {
                  if (id == null) return;
                  setState(() {
                    _template =
                        widget.templates.firstWhere((t) => t.id == id);
                    _areaCtrl.text = _template.areaDefault;
                    _initAnswers();
                  });
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          const Text('Selecione a área / ambiente:',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 6),
          TextField(
            controller: _areaCtrl,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.card,
              prefixIcon: const Icon(Icons.apartment),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Avalie os critérios (${_template.framework}):',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ..._template.categories.map((cat) {
            final avg = _categoryAvgFive(cat);
            final shortCode =
                cat.code.length >= 2 ? cat.code.substring(0, 2) : cat.code;
            final catItems = _itemRecords
                .where((r) => r.categoryId == cat.id)
                .toList();

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: cat.color,
                  child: Text(
                    shortCode.toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                ),
                title: Text(cat.name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  catItems.isEmpty
                      ? cat.subtitle
                      : '${cat.subtitle} • ${catItems.length} item(ns) registrado(s)',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12),
                ),
                trailing: Text(
                  '${avg.toStringAsFixed(1)}/5',
                  style: TextStyle(
                      color: avg >= 4 ? AppColors.green : AppColors.yellow,
                      fontWeight: FontWeight.bold),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: cat.color),
                        ),
                        onPressed: () => _openItemRegister(cat),
                        icon: Icon(Icons.add_circle_outline, color: cat.color),
                        label: Text(
                          'Registrar situação / item com opções (${cat.name})',
                          style: TextStyle(color: cat.color, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                  if (catItems.isNotEmpty)
                    ...catItems.map(
                      (item) => Container(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.itemIdentified,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Ações: ${item.allChosenActions.join(", ")}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted),
                                  ),
                                  Text(
                                    'Prazo: ${formatDateBr(item.deadlineDate)}',
                                    style: const TextStyle(
                                        fontSize: 11, color: AppColors.green),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: () =>
                                  _openItemRegister(cat, editing: item),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.red),
                              onPressed: () => setState(() =>
                                  _itemRecords.removeWhere(
                                      (e) => e.id == item.id)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ...cat.questions.map((q) {
                    final ans = _answers[q.id]!;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(q.text, style: const TextStyle(fontSize: 13)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(6, (score) {
                              final selected = ans.score == score;
                              return ChoiceChip(
                                label: Text('$score'),
                                selected: selected,
                                selectedColor: score >= 4
                                    ? AppColors.green
                                    : (score == 3
                                        ? AppColors.yellow
                                        : AppColors.red),
                                onSelected: (_) {
                                  setState(() {
                                    _answers[q.id] = ans.copyWith(
                                      score: score,
                                      hasRecordedProblem: score <= 2,
                                    );
                                  });
                                },
                              );
                            }),
                          ),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: () => _pickPhoto(q.id),
                                icon: const Icon(Icons.camera_alt, size: 16),
                                label: Text(ans.photoPath == null
                                    ? 'Evidência (Foto)'
                                    : 'Foto anexada ✓'),
                              ),
                              const Spacer(),
                              Checkbox(
                                value: ans.hasRecordedProblem,
                                onChanged: (v) {
                                  setState(() {
                                    _answers[q.id] = ans.copyWith(
                                        hasRecordedProblem: v ?? false);
                                  });
                                },
                              ),
                              const Text('Registrar problema',
                                  style: TextStyle(fontSize: 12)),
                            ],
                          ),
                          if (ans.photoPath != null &&
                              File(ans.photoPath!).existsSync())
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(ans.photoPath!),
                                  height: 80,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          TextField(
                            decoration: const InputDecoration(
                              hintText: 'Observação específica (opcional)',
                              isDense: true,
                            ),
                            onChanged: (val) {
                              _answers[q.id] = ans.copyWith(observation: val);
                            },
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          TextField(
            controller: _obsCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Observações gerais (opcional)',
              filled: true,
              fillColor: AppColors.card,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _finish,
            icon: const Icon(Icons.check_circle, color: Colors.white),
            label: const Text(
              'Finalizar Auditoria',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class AuditResultScreen extends StatelessWidget {
  final AuditRecord audit;
  final VoidCallback onGeneratePlan;

  const AuditResultScreen({
    super.key,
    required this.audit,
    required this.onGeneratePlan,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = audit.overallPercent >= 85
        ? AppColors.green
        : (audit.overallPercent >= 65 ? AppColors.yellow : AppColors.red);

    return Scaffold(
      appBar: AppBar(title: const Text('Resultado da Auditoria')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: ComplianceGauge(percent: audit.overallPercent)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: badgeColor),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: badgeColor, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(audit.statusLabel,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(audit.statusDescription,
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('Resumo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _summaryRow(Icons.check_circle, AppColors.green,
                    'Itens Conformes', '${audit.compliantCount}'),
                _summaryRow(Icons.warning_amber, AppColors.yellow, 'Atenções',
                    '${audit.attentionCount}'),
                _summaryRow(Icons.cancel, AppColors.red, 'Não Conformes',
                    '${audit.nonCompliantCount}'),
                _summaryRow(Icons.list_alt, AppColors.blue, 'Total Avaliado',
                    '${audit.answers.length}'),
              ],
            ),
          ),
          if (audit.itemRecords.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('Registros e Decisões por Senso',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...audit.itemRecords.map(
              (r) => Card(
                color: AppColors.card,
                child: ListTile(
                  title: Text('${r.senseName}: ${r.itemIdentified}'),
                  subtitle: Text(
                      'Decisão: ${r.decision}\nPrazo: ${formatDateBr(r.deadlineDate)}'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text('Por Senso / Critério',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...audit.categories.map((cat) {
            final p = audit.categoryPercent(cat.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(cat.name,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: p / 100.0,
                        minHeight: 10,
                        backgroundColor: AppColors.border,
                        color: p >= 85
                            ? AppColors.green
                            : (p >= 65 ? AppColors.yellow : AppColors.red),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 42,
                    child: Text('${p.round()}%',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AiAnalysisScreen(
                          audit: audit,
                          onGeneratePlan: onGeneratePlan,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.smart_toy, color: Colors.white),
                  label: const Text('Ver Análise IA',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: AppColors.card),
                onPressed: () => ExportService.exportAuditPdf(audit),
                icon: const Icon(Icons.picture_as_pdf),
                tooltip: 'Exportar PDF',
              ),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: AppColors.card),
                onPressed: () => ExportService.exportAuditExcelCsv(audit),
                icon: const Icon(Icons.table_chart),
                tooltip: 'Exportar Excel (CSV)',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(IconData icon, Color color, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class AiAnalysisScreen extends StatelessWidget {
  final AuditRecord audit;
  final VoidCallback onGeneratePlan;

  const AiAnalysisScreen({
    super.key,
    required this.audit,
    required this.onGeneratePlan,
  });

  @override
  Widget build(BuildContext context) {
    final analysis = audit.analysis;
    if (analysis == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Análise e Recomendações')),
        body: const Center(child: Text('Análise não disponível.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Análise e Recomendações')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.blue.withValues(alpha: 0.5)),
            ),
            child: Column(
              children: [
                const Icon(Icons.smart_toy, size: 42, color: AppColors.blue),
                const SizedBox(height: 8),
                const Text('Análise Inteligente',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  analysis.generatedByExternalAi
                      ? 'Gerado por IA externa com dados reais'
                      : 'Gerado pelo Motor Inteligente Offline (100% baseado nos dados)',
                  style:
                      const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(analysis.diagnosis, textAlign: TextAlign.center),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: '1. Problemas e Itens Reais Registrados',
            icon: Icons.fact_check,
            color: AppColors.red,
            items: analysis.recordedProblems.isEmpty
                ? ['Nenhum problema ou desvio crítico foi registrado manualmente.']
                : analysis.recordedProblems,
          ),
          _sectionCard(
            title: '2. Possíveis Causas (Hipóteses para Verificar)',
            icon: Icons.psychology,
            color: AppColors.yellow,
            items: analysis.possibleCauses.isEmpty
                ? ['Nenhuma hipótese de falha relevante identificada.']
                : analysis.possibleCauses,
          ),
          _sectionCard(
            title: '3. Pontos Fortes',
            icon: Icons.check_circle,
            color: AppColors.green,
            items: analysis.strengths,
          ),
          _sectionCard(
            title: '4. Recomendações & Prioridade',
            icon: Icons.lightbulb,
            color: AppColors.blue,
            items: [
              'Prioridade: ${analysis.priorityOrder}',
              ...analysis.recommendations,
              'Próxima avaliação sugerida em ${analysis.nextAuditDays} dias.',
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: () {
              onGeneratePlan();
              Navigator.pop(context);
            },
            icon: const Icon(Icons.playlist_add_check, color: Colors.white),
            label: const Text(
              'Gerar Plano de Ação Automático',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<String> items,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text('• $e', style: const TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}
