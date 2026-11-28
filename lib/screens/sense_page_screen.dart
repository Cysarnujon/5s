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
  late TextEditingController _problemCtrl;
  late TextEditingController _obsCtrl;
  late TextEditingController _respCtrl;
  bool _manualExpand = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _problemCtrl =
        TextEditingController(text: widget.answer.problemDescription);
    _obsCtrl = TextEditingController(text: widget.answer.observation);
    _respCtrl = TextEditingController(
      text: widget.answer.responsible.isEmpty
          ? widget.defaultResponsible
          : widget.answer.responsible,
    );
  }

  @override
  void dispose() {
    _problemCtrl.dispose();
    _obsCtrl.dispose();
    _respCtrl.dispose();
    super.dispose();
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
    final showDetails = _manualExpand || ans.compliance.needsAction;
    final options = SenseActionLibrary.optionsFor(widget.category.id);
    final selectedSet = ans.chosenAction
        .split(', ')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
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
                      hasRecordedProblem: c.needsAction,
                      responsible: _respCtrl.text.trim(),
                      dueDate: ans.dueDate ??
                          DateTime.now().add(const Duration(days: 7)),
                    ),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.camera_alt, size: 16),
                label: Text(ans.photoPath == null ? 'Foto' : 'Foto ✓'),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () =>
                    setState(() => _manualExpand = !_manualExpand),
                icon: Icon(
                  showDetails
                      ? Icons.keyboard_arrow_up
                      : Icons.edit_note,
                  size: 18,
                ),
                label: Text(showDetails ? 'Ocultar detalhes' : 'Detalhes / Ação'),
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
          if (showDetails) ...[
            const Divider(height: 16),
            if (ans.compliance.needsAction)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ans.compliance.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Desvio identificado (${ans.compliance.label}): descreva o problema e escolha uma ação abaixo.',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            TextField(
              controller: _problemCtrl,
              onChanged: (v) => widget.onChanged(
                ans.copyWith(problemDescription: v, hasRecordedProblem: true),
              ),
              decoration: const InputDecoration(
                labelText: 'Problema (o que está errado)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            ExpandableActionBar(
              title: 'Sugestões e Ação Escolhida',
              options: options,
              selectedOptions: selectedSet,
              accentColor: widget.category.color,
              onChanged: (sel, custSel, custTxt) {
                final all = [
                  ...sel,
                  if (custSel && custTxt.trim().isNotEmpty) custTxt.trim(),
                ];
                widget.onChanged(
                  ans.copyWith(chosenAction: all.join(', ')),
                );
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _obsCtrl,
              onChanged: (v) =>
                  widget.onChanged(ans.copyWith(observation: v)),
              decoration: const InputDecoration(
                labelText: 'Observação (explicar a situação)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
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
            Wrap(
              spacing: 6,
              children: TaskStatus.values.map((st) {
                return ChoiceChip(
                  label: Text(st.label, style: const TextStyle(fontSize: 11)),
                  selected: ans.actionStatus == st,
                  onSelected: (_) =>
                      widget.onChanged(ans.copyWith(actionStatus: st)),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
