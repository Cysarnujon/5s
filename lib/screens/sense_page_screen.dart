import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/sense_action_library.dart';
import '../models/audit_models.dart';
import '../widgets/five_s_widgets.dart';
import 'item_action_screens.dart';

class SensePageResult {
  final Map<String, QuestionScore> answers;
  final List<SenseItemRecord> items;

  const SensePageResult({
    required this.answers,
    required this.items,
  });
}

class SensePageScreen extends StatefulWidget {
  final CategoryCriteria category;
  final Map<String, QuestionScore> initialAnswers;
  final List<SenseItemRecord> initialItems;
  final String defaultResponsible;

  const SensePageScreen({
    super.key,
    required this.category,
    required this.initialAnswers,
    required this.initialItems,
    required this.defaultResponsible,
  });

  @override
  State<SensePageScreen> createState() => _SensePageScreenState();
}

class _SensePageScreenState extends State<SensePageScreen> {
  late Map<String, QuestionScore> _answers;
  late List<SenseItemRecord> _items;

  @override
  void initState() {
    super.initState();
    _answers = Map<String, QuestionScore>.from(widget.initialAnswers);
    _items = List<SenseItemRecord>.from(widget.initialItems);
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
      SensePageResult(answers: _answers, items: _items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = SenseActionLibrary.senseTitle(widget.category.id);
    final objective = SenseActionLibrary.senseObjective(widget.category.id);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.category.name),
          bottom: TabBar(
            indicatorColor: widget.category.color,
            tabs: [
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
                'Nenhum item ou situação registrada neste senso ainda.\nToque no botão acima para registrar com lista de opções.',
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
                      onPressed: () => setState(() =>
                          _items.removeWhere((e) => e.id == item.id)),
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
    final actionSummary = topics
        .expand((t) => t.actions)
        .toSet()
        .join(', ');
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
      ),
    ];
    _syncAndEmit(updated);
  }

  Future<void> _pickActionsSheet(int topicIndex) async {
    final topic = widget.answer.topics[topicIndex];
    final recognition = SenseActionLibrary.recognizeSituation(
      topic.title,
      forcedCategoryId: widget.category.id,
    );
    final baseOptions = SenseActionLibrary.optionsFor(widget.category.id);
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
                              activeColor: widget.category.color,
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
                            final custom = await _showCreateActionDialog();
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

    if (result != null && mounted) {
      final list = List<QuestionTopic>.from(widget.answer.topics);
      list[topicIndex] = topic.copyWith(actions: result);
      _syncAndEmit(list);
    }
  }

  Future<String?> _showCreateActionDialog() async {
    final ctrl = TextEditingController();
    final created = await showDialog<String>(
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
            child: const Text('Adicionar',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return created;
  }

  Future<void> _addCustomActionToTopic(int topicIndex) async {
    final custom = await _showCreateActionDialog();
    if (custom != null && custom.isNotEmpty && mounted) {
      final list = List<QuestionTopic>.from(widget.answer.topics);
      final current = List<String>.from(list[topicIndex].actions);
      if (!current.contains(custom)) {
        current.add(custom);
      }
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ans = widget.answer;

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
          // 1. PERGUNTA
          Text(
            widget.question.text,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          // 2. PROBLEMA (O QUE ESTÁ ERRADO) LOGO ABAIXO DA PERGUNTA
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

          // 3. LISTA DE TÓPICOS COM 3 PONTINHOS (⋮)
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
                        onTap: () => _pickActionsSheet(idx),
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
                          _pickActionsSheet(idx);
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

          // 4. FOTO, OBSERVAÇÃO, RESPONSÁVEL E PRAZO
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

          // 5. STATUS (PENDENTE / EM ANDAMENTO / CONCLUÍDO)
          const Divider(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: TaskStatus.values.map((st) {
              return ChoiceChip(
                label: Text(st.label, style: const TextStyle(fontSize: 11)),
                selected: ans.actionStatus == st,
                selectedColor: AppColors.blue,
                onSelected: (_) =>
                    widget.onChanged(ans.copyWith(actionStatus: st)),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),

          // 6. CONFORME / PARCIAL / NÃO CONFORME / NÃO APLICÁVEL (ABAIXO DE PENDENTE...)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: AnswerCompliance.values.map((c) {
              final selected = ans.compliance == c;
              return ChoiceChip(
                label: Text(
                  c.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? Colors.white : Colors.white70,
                  ),
                ),
                selected: selected,
                selectedColor: c.color,
                onSelected: (_) {
                  widget.onChanged(
                    ans.copyWith(
                      compliance: c,
                      hasRecordedProblem:
                          c.needsAction || ans.topics.isNotEmpty,
                      responsible: _respCtrl.text.trim(),
                      dueDate: ans.dueDate ??
                          DateTime.now().add(const Duration(days: 7)),
                    ),
                  );
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
