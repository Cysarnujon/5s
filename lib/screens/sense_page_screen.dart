import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/area_hierarchy_data.dart';
import '../data/sense_action_library.dart';
import '../models/audit_models.dart';
import '../widgets/five_s_widgets.dart';
import 'area_selection_screen.dart';
import 'item_action_screens.dart';

class SensePageResult {
  final Map<String, QuestionScore> answers;
  final List<QuestionTopic> senseTopics;
  final List<SenseItemRecord> items;
  final List<String> consumedInboxIds;
  final String? updatedAreaLabel;

  const SensePageResult({
    required this.answers,
    required this.senseTopics,
    required this.items,
    this.consumedInboxIds = const [],
    this.updatedAreaLabel,
  });
}

class SensePageScreen extends StatefulWidget {
  final CategoryCriteria category;
  final String areaLabel;
  final AuditMode auditMode;
  final List<OrgCategory> customCategories;
  final Future<void> Function(List<OrgCategory>)? onSaveCustomCategories;
  final Map<String, QuestionScore> initialAnswers;
  final List<QuestionTopic> initialSenseTopics;
  final List<SenseItemRecord> initialItems;
  final List<QuestionTopic> inboxTopics;
  final String defaultResponsible;
  final Future<void> Function(QuestionTopic)? onSendTopicToPlan;

  const SensePageScreen({
    super.key,
    required this.category,
    this.areaLabel = '',
    this.auditMode = AuditMode.pessoal,
    this.customCategories = const [],
    this.onSaveCustomCategories,
    required this.initialAnswers,
    this.initialSenseTopics = const [],
    required this.initialItems,
    this.inboxTopics = const [],
    required this.defaultResponsible,
    this.onSendTopicToPlan,
  });

  @override
  State<SensePageScreen> createState() => _SensePageScreenState();
}

class _SensePageScreenState extends State<SensePageScreen> {
  late Map<String, QuestionScore> _answers;
  late List<QuestionTopic> _senseTopics;
  late List<SenseItemRecord> _items;
  late List<OrgCategory> _customCategories;
  late String _currentAreaLabel;
  final List<String> _consumedInboxIds = [];
  final _topicCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _answers = Map<String, QuestionScore>.from(widget.initialAnswers);
    _senseTopics = List<QuestionTopic>.from(widget.initialSenseTopics);
    _items = List<SenseItemRecord>.from(widget.initialItems);
    _customCategories = List<OrgCategory>.from(widget.customCategories);
    _currentAreaLabel = widget.areaLabel;
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  Future<void> _changeArea() async {
    final selection = await Navigator.push<AreaSelectionResult>(
      context,
      MaterialPageRoute(
        builder: (_) => AreaSelectionScreen(
          initialMode: widget.auditMode,
          customCategories: _customCategories,
          defaultResponsible: widget.defaultResponsible,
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
      setState(() => _currentAreaLabel = selection.formattedAreaTitle);
    }
  }

  void _addSenseTopic() {
    final text = _topicCtrl.text.trim();
    if (text.isEmpty) return;
    _topicCtrl.clear();
    setState(() {
      _senseTopics.add(
        QuestionTopic(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: text,
          categoryId: widget.category.id,
        ),
      );
    });
  }

  Future<void> _pullFromInbox() async {
    final available = widget.inboxTopics
        .where((t) => !_consumedInboxIds.contains(t.id))
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Não há tópicos pendentes na Caixa de Entrada.')),
      );
      return;
    }

    final picked = await showModalBottomSheet<QuestionTopic>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Puxar tópico da Caixa de Entrada',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
            ...available.map(
              (t) => Card(
                color: AppColors.card,
                child: ListTile(
                  leading: const Icon(Icons.inbox, color: AppColors.blue),
                  title: Text(t.title),
                  subtitle: t.actions.isEmpty
                      ? null
                      : Text('Ações: ${t.actions.join(", ")}'),
                  trailing: const Icon(Icons.add_circle_outline),
                  onTap: () => Navigator.pop(ctx, t),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        _senseTopics.add(picked.copyWith(categoryId: widget.category.id));
        _consumedInboxIds.add(picked.id);
      });
    }
  }

  Future<void> _pickActionsForSenseTopic(int index) async {
    final topic = _senseTopics[index];
    final updated = await showTopicActionsSheet(
      context: context,
      categoryId: widget.category.id,
      accentColor: widget.category.color,
      topic: topic,
    );
    if (updated != null && mounted) {
      setState(() => _senseTopics[index] = updated);
    }
  }

  Future<void> _createCustomActionForSenseTopic(int index) async {
    final custom = await showCreateActionDialog(context);
    if (custom != null && custom.isNotEmpty && mounted) {
      final topic = _senseTopics[index];
      final next = List<String>.from(topic.actions);
      if (!next.contains(custom)) next.add(custom);
      setState(() => _senseTopics[index] = topic.copyWith(actions: next));
    }
  }

  Future<void> _openRegisterItem({SenseItemRecord? editing}) async {
    final res = await Navigator.push<SenseItemRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => SenseItemRegisterScreen(
          category: widget.category,
          initialRecord: editing,
        ),
      ),
    );
    if (res != null && mounted) {
      setState(() {
        if (editing != null) {
          final idx = _items.indexWhere((e) => e.id == editing.id);
          if (idx >= 0) {
            _items[idx] = res;
          } else {
            _items.add(res);
          }
        } else {
          _items.add(res);
        }
      });
    }
  }

  void _saveAndClose() {
    Navigator.pop(
      context,
      SensePageResult(
        answers: _answers,
        senseTopics: _senseTopics,
        items: _items,
        consumedInboxIds: _consumedInboxIds,
        updatedAreaLabel: _currentAreaLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = SenseActionLibrary.senseTitle(widget.category.id);
    final objective = SenseActionLibrary.senseObjective(widget.category.id);
    final questionTopicsCount = _answers.values
        .fold<int>(0, (sum, a) => sum + a.topics.length);
    final totalTopics = _senseTopics.length + questionTopicsCount;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.category.name),
          actions: [
            TextButton.icon(
              onPressed: _changeArea,
              icon: const Icon(Icons.swap_horiz,
                  size: 18, color: AppColors.blue),
              label: const Text(
                'Trocar',
                style: TextStyle(
                    color: AppColors.blue, fontWeight: FontWeight.bold),
              ),
            ),
          ],
          bottom: TabBar(
            indicatorColor: widget.category.color,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            labelStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            unselectedLabelStyle: const TextStyle(fontSize: 13),
            tabs: [
              Tab(text: 'Tópicos ($totalTopics)'),
              Tab(text: 'Perguntas (${widget.category.questions.length})'),
              Tab(text: 'Registros (${_items.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              color: widget.category.color.withValues(alpha: 0.14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_currentAreaLabel.isNotEmpty) ...[
                    InkWell(
                      onTap: _changeArea,
                      child: Row(
                        children: [
                          Icon(Icons.place,
                              size: 14, color: widget.category.color),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _currentAreaLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: widget.category.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Objetivo: $objective',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildTopicsTab(),
                  _buildQuestionsTab(),
                  _buildRecordsTab(),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _saveAndClose,
                    icon: const Icon(Icons.check, color: Colors.white),
                    label: const Text(
                      'Salvar e Voltar para Auditoria',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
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

  Widget _buildTopicsTab() {
    final availableInbox = widget.inboxTopics
        .where((t) => !_consumedInboxIds.contains(t.id))
        .length;
    final questionTopics =
        _answers.values.expand((a) => a.topics).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _topicCtrl,
                onSubmitted: (_) => _addSenseTopic(),
                decoration: InputDecoration(
                  labelText: 'Adicionar tópico em ${widget.category.name}',
                  hintText: 'Ex.: Camisas que não uso mais...',
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(
                  backgroundColor: widget.category.color),
              onPressed: _addSenseTopic,
              icon: const Icon(Icons.add, color: Colors.white),
            ),
          ],
        ),
        if (availableInbox > 0) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _pullFromInbox,
            icon: const Icon(Icons.move_to_inbox),
            label: Text('Puxar da Caixa de Entrada ($availableInbox)'),
          ),
        ],
        const SizedBox(height: 14),
        if (_senseTopics.isEmpty && questionTopics.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nenhum tópico neste senso ainda.\nAdicione acima ou nas perguntas.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          ),
        ...List.generate(_senseTopics.length, (idx) {
          final topic = _senseTopics[idx];
          return Card(
            color: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            child: ListTile(
              onTap: () => _pickActionsForSenseTopic(idx),
              leading:
                  Icon(Icons.circle, size: 10, color: widget.category.color),
              title: Text(topic.title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                topic.actions.isEmpty
                    ? 'Toque nos 3 pontinhos (⋮) para escolher ações'
                    : 'Ações: ${topic.actions.join(", ")}',
                style: TextStyle(
                  fontSize: 12,
                  color: topic.actions.isEmpty
                      ? AppColors.textMuted
                      : AppColors.green,
                ),
              ),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                color: AppColors.surface,
                onSelected: (choice) async {
                  if (choice == 'actions') {
                    await _pickActionsForSenseTopic(idx);
                  } else if (choice == 'custom') {
                    await _createCustomActionForSenseTopic(idx);
                  } else if (choice == 'plan' &&
                      widget.onSendTopicToPlan != null) {
                    await widget.onSendTopicToPlan!(topic);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Tópico enviado ao Plano de Ação!'),
                          backgroundColor: AppColors.green,
                        ),
                      );
                    }
                  } else if (choice == 'remove') {
                    setState(() => _senseTopics.removeAt(idx));
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'actions',
                    child: Text('Sugestões e ações escolhidas'),
                  ),
                  const PopupMenuItem(
                    value: 'custom',
                    child: Text('Criar outra ação'),
                  ),
                  if (widget.onSendTopicToPlan != null)
                    const PopupMenuItem(
                      value: 'plan',
                      child: Text('Enviar para Plano de Ação'),
                    ),
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Remover tópico'),
                  ),
                ],
              ),
            ),
          );
        }),
        if (questionTopics.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Tópicos adicionados nas Perguntas:',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          ...questionTopics.map(
            (t) => Card(
              color: AppColors.surface,
              child: ListTile(
                dense: true,
                leading: Icon(Icons.subdirectory_arrow_right,
                    color: widget.category.color),
                title: Text(t.title),
                subtitle: Text(
                  t.actions.isEmpty
                      ? 'Sem ações ainda'
                      : 'Ações: ${t.actions.join(", ")}',
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuestionsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: widget.category.questions.map((q) {
        final ans = _answers[q.id]!;
        return _QuestionAuditCard(
          category: widget.category,
          question: q,
          answer: ans,
          defaultResponsible: widget.defaultResponsible,
          onChanged: (updated) {
            setState(() => _answers[q.id] = updated);
          },
        );
      }).toList(),
    );
  }

  Widget _buildRecordsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.category.color,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => _openRegisterItem(),
          icon: const Icon(Icons.add_circle_outline, color: Colors.white),
          label: const Text(
            'Novo Registro com Opções',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 14),
        if (_items.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nenhum registro detalhado neste senso ainda.\nToque no botão acima para registrar com lista de opções.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          )
        else
          ..._items.map(
            (item) => Card(
              color: AppColors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.border),
              ),
              child: ListTile(
                title: Text(item.itemIdentified,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  'Ações: ${item.allChosenActions.join(", ")}\nPrazo: ${formatDateBr(item.deadlineDate)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () => _openRegisterItem(editing: item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 20, color: AppColors.red),
                      onPressed: () => setState(
                          () => _items.removeWhere((e) => e.id == item.id)),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

Future<String?> showCreateActionDialog(BuildContext context) async {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Criar outra ação'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Digite a ação personalizada...',
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: const Text('Adicionar', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}

Future<QuestionTopic?> showTopicActionsSheet({
  required BuildContext context,
  required String categoryId,
  required Color accentColor,
  required QuestionTopic topic,
}) async {
  final recognition = SenseActionLibrary.recognizeSituation(
    topic.title,
    forcedCategoryId: categoryId,
  );
  final baseOptions = SenseActionLibrary.optionsFor(categoryId);
  final allOptions = <String>{
    ...baseOptions,
    ...topic.actions,
  }.toList();
  final selected = Set<String>.from(topic.actions);

  final result = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheet) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sugestões e Ações — "${topic.title}"',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    recognition.smartTip,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 260,
                    child: Scrollbar(
                      thumbVisibility: true,
                      child: ListView.builder(
                        itemCount: allOptions.length,
                        itemBuilder: (_, i) {
                          final opt = allOptions[i];
                          final isStar =
                              recognition.highlightedOptions.contains(opt);
                          return CheckboxListTile(
                            dense: true,
                            value: selected.contains(opt),
                            activeColor: accentColor,
                            title: Text(
                              isStar ? '★ $opt' : opt,
                              style: TextStyle(
                                fontSize: 13,
                                color:
                                    isStar ? AppColors.yellow : Colors.white,
                              ),
                            ),
                            onChanged: (v) {
                              setSheet(() {
                                if (v ?? false) {
                                  selected.add(opt);
                                } else {
                                  selected.remove(opt);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final custom = await showCreateActionDialog(ctx);
                          if (custom != null && custom.isNotEmpty) {
                            setSheet(() {
                              if (!allOptions.contains(custom)) {
                                allOptions.add(custom);
                              }
                              selected.add(custom);
                            });
                          }
                        },
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Criar outra ação'),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.green),
                        onPressed: () =>
                            Navigator.pop(ctx, selected.toList()),
                        child: const Text('Confirmar',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  if (result == null) return null;
  return topic.copyWith(actions: result);
}

class _QuestionAuditCard extends StatefulWidget {
  final CategoryCriteria category;
  final AuditQuestion question;
  final QuestionScore answer;
  final String defaultResponsible;
  final void Function(QuestionScore) onChanged;

  const _QuestionAuditCard({
    required this.category,
    required this.question,
    required this.answer,
    required this.defaultResponsible,
    required this.onChanged,
  });

  @override
  State<_QuestionAuditCard> createState() => _QuestionAuditCardState();
}

class _QuestionAuditCardState extends State<_QuestionAuditCard>
    with AutomaticKeepAliveClientMixin {
  final _picker = ImagePicker();
  final _topicInputCtrl = TextEditingController();
  late TextEditingController _obsCtrl;
  late TextEditingController _respCtrl;
  bool _showExtras = false;
  bool _showMarkings = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _obsCtrl = TextEditingController(text: widget.answer.observation);
    _respCtrl = TextEditingController(
      text: widget.answer.responsible.isEmpty
          ? widget.defaultResponsible
          : widget.answer.responsible,
    );
  }

  @override
  void dispose() {
    _topicInputCtrl.dispose();
    _obsCtrl.dispose();
    _respCtrl.dispose();
    super.dispose();
  }

  void _syncAndEmit(List<QuestionTopic> topics) {
    final probSummary = topics.map((t) => t.title).join('; ');
    final actionSummary =
        topics.expand((t) => t.actions).toSet().join(', ');
    widget.onChanged(
      widget.answer.copyWith(
        topics: topics,
        problemDescription: probSummary,
        chosenAction: actionSummary,
        hasRecordedProblem:
            topics.isNotEmpty || widget.answer.compliance.needsAction,
      ),
    );
  }

  void _addTopic() {
    final text = _topicInputCtrl.text.trim();
    if (text.isEmpty) return;
    _topicInputCtrl.clear();
    final updated = [
      ...widget.answer.topics,
      QuestionTopic(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: text,
        categoryId: widget.category.id,
      ),
    ];
    _syncAndEmit(updated);
  }

  Future<void> _pickActions(int topicIndex) async {
    final updated = await showTopicActionsSheet(
      context: context,
      categoryId: widget.category.id,
      accentColor: widget.category.color,
      topic: widget.answer.topics[topicIndex],
    );
    if (updated != null && mounted) {
      final list = List<QuestionTopic>.from(widget.answer.topics);
      list[topicIndex] = updated;
      _syncAndEmit(list);
    }
  }

  Future<void> _addCustomActionToTopic(int topicIndex) async {
    final custom = await showCreateActionDialog(context);
    if (custom != null && custom.isNotEmpty && mounted) {
      final list = List<QuestionTopic>.from(widget.answer.topics);
      final current = List<String>.from(list[topicIndex].actions);
      if (!current.contains(custom)) current.add(custom);
      list[topicIndex] = list[topicIndex].copyWith(actions: current);
      _syncAndEmit(list);
    }
  }

  Future<void> _pickPhoto() async {
    final img =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (img != null && mounted) {
      widget.onChanged(widget.answer.copyWith(photoPath: img.path));
    }
  }

  Future<void> _pickDueDate() async {
    final initial =
        widget.answer.dueDate ?? DateTime.now().add(const Duration(days: 7));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      widget.onChanged(widget.answer.copyWith(dueDate: picked));
    }
  }

  Widget _singleLineButton({
    required String label,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? activeColor : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? activeColor : AppColors.border,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                selected ? '✓ $label' : label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? Colors.white : Colors.white70,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ans = widget.answer;
    final visibleCompliances = AnswerCompliance.values
        .where((c) => c != AnswerCompliance.naoAplicavel)
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ans.compliance.needsAction
              ? ans.compliance.color.withValues(alpha: 0.7)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.question.text,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _topicInputCtrl,
                  onSubmitted: (_) => _addTopic(),
                  decoration: InputDecoration(
                    labelText: 'Problema (o que está errado)',
                    hintText: 'Ex.: Camisas que não uso mais...',
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                    backgroundColor: widget.category.color),
                onPressed: _addTopic,
                icon: const Icon(Icons.add, color: Colors.white),
                tooltip: 'Adicionar tópico',
              ),
            ],
          ),
          if (ans.topics.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...List.generate(ans.topics.length, (idx) {
              final topic = ans.topics[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, size: 8, color: widget.category.color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () => _pickActions(idx),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              topic.title,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              topic.actions.isEmpty
                                  ? 'Toque nos 3 pontinhos (⋮) para escolher ações'
                                  : 'Ações: ${topic.actions.join(", ")}',
                              style: TextStyle(
                                fontSize: 11,
                                color: topic.actions.isEmpty
                                    ? AppColors.textMuted
                                    : AppColors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 20),
                      color: AppColors.surface,
                      onSelected: (choice) {
                        if (choice == 'actions') {
                          _pickActions(idx);
                        } else if (choice == 'custom') {
                          _addCustomActionToTopic(idx);
                        } else if (choice == 'remove') {
                          final list =
                              List<QuestionTopic>.from(widget.answer.topics)
                                ..removeAt(idx);
                          _syncAndEmit(list);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'actions',
                          child: Row(
                            children: [
                              Icon(Icons.playlist_add_check, size: 18),
                              SizedBox(width: 8),
                              Text('Sugestões e ações escolhidas'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'custom',
                          child: Row(
                            children: [
                              Icon(Icons.add_circle_outline, size: 18),
                              SizedBox(width: 8),
                              Text('Criar outra ação'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.red),
                              SizedBox(width: 8),
                              Text('Remover tópico'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
          Row(
            children: [
              TextButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.camera_alt, size: 16),
                label: Text(ans.photoPath == null ? 'Foto' : 'Foto ✓'),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => setState(() => _showExtras = !_showExtras),
                icon: Icon(
                  _showExtras ? Icons.keyboard_arrow_up : Icons.edit_note,
                  size: 18,
                ),
                label: Text(_showExtras
                    ? 'Ocultar obs./prazo'
                    : 'Obs., Responsável e Prazo'),
              ),
            ],
          ),
          if (ans.photoPath != null && File(ans.photoPath!).existsSync())
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(ans.photoPath!),
                  height: 90,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          if (_showExtras) ...[
            TextField(
              controller: _obsCtrl,
              onChanged: (v) =>
                  widget.onChanged(ans.copyWith(observation: v)),
              decoration: const InputDecoration(
                labelText: 'Observação (explicar a situação)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _respCtrl,
                    onChanged: (v) =>
                        widget.onChanged(ans.copyWith(responsible: v)),
                    decoration: const InputDecoration(
                      labelText: 'Responsável',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: _pickDueDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Prazo',
                        isDense: true,
                        suffixIcon: Icon(Icons.calendar_today, size: 16),
                      ),
                      child: Text(
                        ans.dueDate == null
                            ? 'Definir'
                            : formatDateBr(ans.dueDate!),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          InkWell(
            onTap: () => setState(() => _showMarkings = !_showMarkings),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: ans.compliance.color.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.circle, size: 10, color: ans.compliance.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${ans.compliance.label} • ${ans.actionStatus.label}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    _showMarkings ? 'Recolher' : 'Avaliar / Status',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textMuted),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _showMarkings
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          if (_showMarkings) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                _singleLineButton(
                  label: TaskStatus.pendente.label,
                  selected: ans.actionStatus == TaskStatus.pendente,
                  activeColor: AppColors.blue,
                  onTap: () => widget.onChanged(
                      ans.copyWith(actionStatus: TaskStatus.pendente)),
                ),
                const SizedBox(width: 6),
                _singleLineButton(
                  label: TaskStatus.emAndamento.label,
                  selected: ans.actionStatus == TaskStatus.emAndamento,
                  activeColor: AppColors.blue,
                  onTap: () => widget.onChanged(
                      ans.copyWith(actionStatus: TaskStatus.emAndamento)),
                ),
                const SizedBox(width: 6),
                _singleLineButton(
                  label: TaskStatus.concluida.label,
                  selected: ans.actionStatus == TaskStatus.concluida,
                  activeColor: AppColors.blue,
                  onTap: () => widget.onChanged(
                      ans.copyWith(actionStatus: TaskStatus.concluida)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < visibleCompliances.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  _singleLineButton(
                    label: visibleCompliances[i].label,
                    selected: ans.compliance == visibleCompliances[i],
                    activeColor: visibleCompliances[i].color,
                    onTap: () => widget.onChanged(
                      ans.copyWith(
                        compliance: visibleCompliances[i],
                        hasRecordedProblem: visibleCompliances[i].needsAction ||
                            ans.topics.isNotEmpty,
                        responsible: _respCtrl.text.trim(),
                        dueDate: ans.dueDate ??
                            DateTime.now().add(const Duration(days: 7)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
