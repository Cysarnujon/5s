import 'package:flutter/material.dart';
import '../data/area_hierarchy_data.dart';
import '../models/audit_models.dart';
import '../services/export_service.dart';
import '../widgets/five_s_widgets.dart';
import 'area_selection_screen.dart';
import 'sense_page_screen.dart';

class NewAuditScreen extends StatefulWidget {
  final AuditMode initialMode;
  final List<AuditTemplate> templates;
  final AuditTemplate initialTemplate;
  final String auditorName;
  final String? initialArea;
  final String? initialDescription;
  final List<OrgCategory> customCategories;
  final Future<void> Function(List<OrgCategory>)? onSaveCustomCategories;
  final List<QuestionTopic> inboxTopics;
  final Future<void> Function(List<String>)? onConsumeInboxTopics;
  final Future<void> Function(QuestionTopic, String area)? onSendTopicToPlan;

  const NewAuditScreen({
    super.key,
    required this.initialMode,
    required this.templates,
    required this.initialTemplate,
    required this.auditorName,
    this.initialArea,
    this.initialDescription,
    this.customCategories = const [],
    this.onSaveCustomCategories,
    this.inboxTopics = const [],
    this.onConsumeInboxTopics,
    this.onSendTopicToPlan,
  });

  @override
  State<NewAuditScreen> createState() => _NewAuditScreenState();
}

class _NewAuditScreenState extends State<NewAuditScreen> {
  late AuditTemplate _template;
  late String _areaText;
  late String _auditor;
  late TextEditingController _obsCtrl;
  late Map<String, QuestionScore> _answers;
  final List<QuestionTopic> _senseTopics = [];
  final List<SenseItemRecord> _itemRecords = [];
  late List<QuestionTopic> _availableInbox;
  late List<OrgCategory> _customCategories;

  @override
  void initState() {
    super.initState();
    _template = widget.initialTemplate;
    _areaText = (widget.initialArea != null && widget.initialArea!.isNotEmpty)
        ? widget.initialArea!
        : _template.areaDefault;
    _auditor = widget.auditorName;
    _obsCtrl = TextEditingController(text: widget.initialDescription ?? '');
    _availableInbox = List.from(widget.inboxTopics);
    _customCategories = List.from(widget.customCategories);
    _initAnswers();
  }

  @override
  void dispose() {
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
          compliance: AnswerCompliance.conforme,
          weight: q.weight * cat.weight,
        );
      }
    }
  }

  double _categoryPercent(CategoryCriteria cat) {
    final applicable = cat.questions
        .map((q) => _answers[q.id]!)
        .where((a) => a.compliance.isApplicable)
        .toList();
    if (applicable.isEmpty) return 0;
    double sum = 0;
    double max = 0;
    for (final a in applicable) {
      sum += a.score * a.weight;
      max += 5.0 * a.weight;
    }
    return max == 0 ? 0 : (sum / max) * 100.0;
  }

  Future<void> _changeArea() async {
    final selection = await Navigator.push<AreaSelectionResult>(
      context,
      MaterialPageRoute(
        builder: (_) => AreaSelectionScreen(
          initialMode: widget.initialMode,
          customCategories: _customCategories,
          defaultResponsible: _auditor,
          onSaveCustomCategories: (updated) async {
            if (widget.onSaveCustomCategories != null) {
              await widget.onSaveCustomCategories!(updated);
            }
            if (mounted) {
              setState(() => _customCategories = updated);
            }
          },
        ),
      ),
    );
    if (selection != null && mounted) {
      setState(() {
        _areaText = selection.formattedAreaTitle;
        if (selection.responsible.isNotEmpty) {
          _auditor = selection.responsible;
        }
      });
    }
  }

  Future<void> _openSensePage(CategoryCriteria cat) async {
    final initialCatAnswers = <String, QuestionScore>{};
    for (final q in cat.questions) {
      initialCatAnswers[q.id] = _answers[q.id]!;
    }
    final initialCatTopics =
        _senseTopics.where((t) => t.categoryId == cat.id).toList();
    final initialCatItems =
        _itemRecords.where((r) => r.categoryId == cat.id).toList();

    final result = await Navigator.push<SensePageResult>(
      context,
      MaterialPageRoute(
        builder: (_) => SensePageScreen(
          category: cat,
          areaLabel: _areaText,
          auditMode: widget.initialMode,
          customCategories: _customCategories,
          onSaveCustomCategories: (updated) async {
            if (widget.onSaveCustomCategories != null) {
              await widget.onSaveCustomCategories!(updated);
            }
            if (mounted) {
              setState(() => _customCategories = updated);
            }
          },
          initialAnswers: initialCatAnswers,
          initialSenseTopics: initialCatTopics,
          initialItems: initialCatItems,
          inboxTopics: _availableInbox,
          defaultResponsible: _auditor,
          onSendTopicToPlan: widget.onSendTopicToPlan == null
              ? null
              : (t) => widget.onSendTopicToPlan!(t, _areaText),
        ),
      ),
    );

    if (result != null && mounted) {
      if (result.consumedInboxIds.isNotEmpty) {
        _availableInbox
            .removeWhere((t) => result.consumedInboxIds.contains(t.id));
        if (widget.onConsumeInboxTopics != null) {
          await widget.onConsumeInboxTopics!(result.consumedInboxIds);
        }
      }
      setState(() {
        if (result.updatedAreaLabel != null &&
            result.updatedAreaLabel!.isNotEmpty) {
          _areaText = result.updatedAreaLabel!;
        }
        _answers.addAll(result.answers);
        _senseTopics.removeWhere((t) => t.categoryId == cat.id);
        _senseTopics.addAll(result.senseTopics);
        _itemRecords.removeWhere((r) => r.categoryId == cat.id);
        _itemRecords.addAll(result.items);
      });
    }
  }

  void _finish() {
    final record = AuditRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      templateId: _template.id,
      templateName: _template.name,
      area: _areaText.trim().isEmpty ? _template.areaDefault : _areaText.trim(),
      auditor: _auditor,
      mode: _template.mode,
      createdAt: DateTime.now(),
      categories: _template.categories,
      answers: _answers.values.toList(),
      senseTopics: List.from(_senseTopics),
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
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
        children: [
          InkWell(
            onTap: _changeArea,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.place, size: 16, color: AppColors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _areaText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Text(
                    'Trocar',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.blue,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_template.categories.length, (index) {
            final cat = _template.categories[index];
            final pct = _categoryPercent(cat);
            final badgeLabel = _template.framework == '5S'
                ? '${index + 1}S'
                : (cat.code.length >= 2
                    ? cat.code.substring(0, 2).toUpperCase()
                    : cat.code.toUpperCase());

            final catAnswers =
                cat.questions.map((q) => _answers[q.id]!).toList();
            final deviations =
                catAnswers.where((a) => a.compliance.needsAction).length;
            final catTopicsCount =
                _senseTopics.where((t) => t.categoryId == cat.id).length +
                    catAnswers.fold<int>(0, (s, a) => s + a.topics.length);
            final catItemsCount =
                _itemRecords.where((r) => r.categoryId == cat.id).length;

            final infoParts = <String>[
              '${cat.questions.length} perg.',
              if (catTopicsCount > 0) '$catTopicsCount tóp.',
              if (deviations > 0) '$deviations desv.',
              if (catItemsCount > 0) '$catItemsCount reg.',
            ].join(' • ');

            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: deviations > 0
                      ? AppColors.yellow.withValues(alpha: 0.7)
                      : AppColors.border,
                ),
              ),
              child: ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                leading: CircleAvatar(
                  radius: 17,
                  backgroundColor: cat.color,
                  child: Text(
                    badgeLabel,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                ),
                title: Text(
                  '${cat.code} – ${cat.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text(
                  infoParts,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 11),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${pct.round()}%',
                      style: TextStyle(
                        color: pct >= 85
                            ? AppColors.green
                            : (pct >= 65 ? AppColors.yellow : AppColors.red),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right,
                        size: 18, color: AppColors.textMuted),
                  ],
                ),
                onTap: () => _openSensePage(cat),
              ),
            );
          }),
          const SizedBox(height: 8),
          TextField(
            controller: _obsCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Observações gerais (opcional)',
              isDense: true,
              filled: true,
              fillColor: AppColors.card,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _finish,
            icon: const Icon(Icons.check_circle, color: Colors.white),
            label: const Text(
              'Finalizar Auditoria',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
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
                _summaryRow(Icons.check_circle, AppColors.green, 'Conformes',
                    '${audit.compliantCount}'),
                _summaryRow(Icons.warning_amber, AppColors.yellow, 'Parciais',
                    '${audit.attentionCount}'),
                _summaryRow(Icons.cancel, AppColors.red, 'Não Conformes',
                    '${audit.nonCompliantCount}'),
                _summaryRow(Icons.list_alt, AppColors.blue, 'Total Avaliado',
                    '${audit.totalApplicableCount}'),
              ],
            ),
          ),
          if (audit.senseTopics.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('Tópicos Registrados por Senso',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...audit.senseTopics.map(
              (t) => Card(
                color: AppColors.card,
                child: ListTile(
                  title: Text(t.title),
                  subtitle: Text(
                    t.actions.isEmpty
                        ? 'Sem ações definidas'
                        : 'Ações: ${t.actions.join(", ")}',
                  ),
                ),
              ),
            ),
          ],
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
                ? ['Nenhum problema ou desvio crítico foi registrado.']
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
