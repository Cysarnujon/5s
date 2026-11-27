import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/audit_models.dart';
import '../services/ai_analysis_service.dart';
import '../widgets/five_s_widgets.dart';

class ActionPlanScreen extends StatefulWidget {
  final List<ActionTask> tasks;
  final Future<void> Function(List<ActionTask>) onChanged;

  const ActionPlanScreen({
    super.key,
    required this.tasks,
    required this.onChanged,
  });

  @override
  State<ActionPlanScreen> createState() => _ActionPlanScreenState();
}

class _ActionPlanScreenState extends State<ActionPlanScreen> {
  late List<ActionTask> _tasks;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tasks = List.from(widget.tasks);
  }

  Future<void> _attachPhoto(int index, bool isBefore) async {
    final img =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (img == null) return;
    setState(() {
      _tasks[index] = isBefore
          ? _tasks[index].copyWith(beforePhotoPath: img.path)
          : _tasks[index].copyWith(afterPhotoPath: img.path);
    });
    await widget.onChanged(_tasks);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Planos de Ação')),
      body: _tasks.isEmpty
          ? const Center(
              child: Text(
                'Nenhuma ação criada ainda.\nFinalize uma auditoria e clique em "Gerar Plano de Ação".',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _tasks.length,
              itemBuilder: (_, i) {
                final t = _tasks[i];
                final done = t.status == TaskStatus.concluida;
                return Card(
                  color: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: t.isOverdue ? AppColors.red : AppColors.border,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: done,
                              onChanged: (v) async {
                                setState(() {
                                  _tasks[i] = t.copyWith(
                                    status: (v ?? false)
                                        ? TaskStatus.concluida
                                        : TaskStatus.pendente,
                                  );
                                });
                                await widget.onChanged(_tasks);
                              },
                            ),
                            Expanded(
                              child: Text(
                                t.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  decoration: done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(t.priority,
                                  style: const TextStyle(fontSize: 11)),
                              backgroundColor: t.priority == 'Alta'
                                  ? AppColors.red.withValues(alpha: 0.3)
                                  : AppColors.blue.withValues(alpha: 0.3),
                            ),
                          ],
                        ),
                        Text(
                          'Área: ${t.area} • Resp.: ${t.responsible} • Prazo: ${formatDateBr(t.dueDate)}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () => _attachPhoto(i, true),
                              icon: const Icon(Icons.photo_camera, size: 16),
                              label: Text(t.beforePhotoPath == null
                                  ? 'Foto Antes'
                                  : 'Antes ✓'),
                            ),
                            TextButton.icon(
                              onPressed: () => _attachPhoto(i, false),
                              icon: const Icon(Icons.verified, size: 16),
                              label: Text(t.afterPhotoPath == null
                                  ? 'Foto Depois'
                                  : 'Depois ✓'),
                            ),
                          ],
                        ),
                        if (t.afterPhotoPath != null &&
                            File(t.afterPhotoPath!).existsSync())
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(t.afterPhotoPath!),
                              height: 90,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class TemplatesScreen extends StatefulWidget {
  final List<AuditTemplate> templates;
  final Future<void> Function(List<AuditTemplate>) onChanged;

  const TemplatesScreen({
    super.key,
    required this.templates,
    required this.onChanged,
  });

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  late List<AuditTemplate> _list;

  @override
  void initState() {
    super.initState();
    _list = List.from(widget.templates);
  }

  Future<void> _addCustomTemplate() async {
    final nameCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final q1Ctrl = TextEditingController();
    final q2Ctrl = TextEditingController();
    String framework = 'Personalizado';

    final created = await showDialog<AuditTemplate>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Novo Modelo Personalizado'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nome do modelo')),
                TextField(
                    controller: areaCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Área padrão')),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: framework,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                        value: 'Personalizado', child: Text('Personalizado')),
                    DropdownMenuItem(value: '5S', child: Text('5S')),
                    DropdownMenuItem(value: 'PDCA', child: Text('PDCA')),
                    DropdownMenuItem(value: '5W2H', child: Text('5W2H')),
                    DropdownMenuItem(value: 'SWOT', child: Text('SWOT')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDlg(() => framework = v);
                  },
                ),
                TextField(
                    controller: q1Ctrl,
                    decoration:
                        const InputDecoration(labelText: 'Pergunta 1')),
                TextField(
                    controller: q2Ctrl,
                    decoration:
                        const InputDecoration(labelText: 'Pergunta 2')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(
                  ctx,
                  AuditTemplate(
                    id: 'tpl_${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    areaDefault: areaCtrl.text.trim().isEmpty
                        ? 'Geral'
                        : areaCtrl.text.trim(),
                    mode: AuditMode.personalizado,
                    framework: framework,
                    categories: [
                      CategoryCriteria(
                        id: 'custom_1',
                        code: 'C1',
                        name: 'Critério Principal',
                        subtitle: 'Avaliação $framework',
                        colorValue: 0xFF7B2CBF,
                        questions: [
                          AuditQuestion(
                            id: 'cq1',
                            text: q1Ctrl.text.trim().isEmpty
                                ? 'Os critérios definidos estão sendo cumpridos?'
                                : q1Ctrl.text.trim(),
                          ),
                          if (q2Ctrl.text.trim().isNotEmpty)
                            AuditQuestion(
                                id: 'cq2', text: q2Ctrl.text.trim()),
                        ],
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    if (created != null) {
      setState(() => _list.add(created));
      await widget.onChanged(_list);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modelos de Auditoria'),
        actions: [
          IconButton(
              onPressed: _addCustomTemplate, icon: const Icon(Icons.add)),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _list.length,
        itemBuilder: (_, i) {
          final t = _list[i];
          return Card(
            color: AppColors.card,
            child: ListTile(
              leading: Icon(Icons.layers, color: t.mode.color),
              title: Text(t.name),
              subtitle: Text(
                  '${t.mode.label} • ${t.framework} • ${t.categories.length} critérios'),
            ),
          );
        },
      ),
    );
  }
}

class CompareAuditsScreen extends StatefulWidget {
  final List<AuditRecord> audits;
  const CompareAuditsScreen({super.key, required this.audits});

  @override
  State<CompareAuditsScreen> createState() => _CompareAuditsScreenState();
}

class _CompareAuditsScreenState extends State<CompareAuditsScreen> {
  late int _idxA;
  late int _idxB;

  @override
  void initState() {
    super.initState();
    _idxA = widget.audits.length > 1 ? 1 : 0; // Anterior
    _idxB = 0; // Mais recente
  }

  @override
  Widget build(BuildContext context) {
    final oldAudit = widget.audits[_idxA];
    final newAudit = widget.audits[_idxB];
    final diff = newAudit.overallPercent - oldAudit.overallPercent;

    return Scaffold(
      appBar: AppBar(title: const Text('Comparar Auditorias')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                DropdownButton<int>(
                  value: _idxA,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  items: List.generate(
                    widget.audits.length,
                    (i) => DropdownMenuItem(
                      value: i,
                      child: Text(
                          'Antes: ${widget.audits[i].area} (${formatDateBr(widget.audits[i].createdAt)})'),
                    ),
                  ),
                  onChanged: (v) {
                    if (v != null) setState(() => _idxA = v);
                  },
                ),
                const Divider(),
                DropdownButton<int>(
                  value: _idxB,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  items: List.generate(
                    widget.audits.length,
                    (i) => DropdownMenuItem(
                      value: i,
                      child: Text(
                          'Depois: ${widget.audits[i].area} (${formatDateBr(widget.audits[i].createdAt)})'),
                    ),
                  ),
                  onChanged: (v) {
                    if (v != null) setState(() => _idxB = v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: diff >= 0 ? AppColors.green : AppColors.red),
            ),
            child: Column(
              children: [
                Text(
                  'Variação: ${diff >= 0 ? "+" : ""}${diff.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: diff >= 0 ? AppColors.green : AppColors.red,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${oldAudit.area} (${oldAudit.overallPercent.round()}%) → ${newAudit.area} (${newAudit.overallPercent.round()}%)',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...newAudit.categories.map((cat) {
            final pNew = newAudit.categoryPercent(cat.id);
            final pOld = oldAudit.categoryPercent(cat.id);
            final delta = pNew - pOld;
            return Card(
              color: AppColors.card,
              child: ListTile(
                title: Text('${cat.code} - ${cat.name}'),
                subtitle: Text(
                    'Antes: ${pOld.round()}%  |  Depois: ${pNew.round()}%'),
                trailing: Text(
                  '${delta >= 0 ? "+" : ""}${delta.round()}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: delta >= 0 ? AppColors.green : AppColors.red,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ConsultantScreen extends StatefulWidget {
  final AuditRecord? latestAudit;
  final String apiKey;
  final String provider;

  const ConsultantScreen({
    super.key,
    required this.latestAudit,
    required this.apiKey,
    required this.provider,
  });

  @override
  State<ConsultantScreen> createState() => _ConsultantScreenState();
}

class _ConsultantScreenState extends State<ConsultantScreen> {
  final _ctrl = TextEditingController();
  final List<Map<String, String>> _messages = [
    {
      'role': 'bot',
      'text':
          'Olá! Sou o Consultor 5S. Pergunte sobre qualquer senso ou peça dicas para melhorar sua última auditoria.',
    }
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    setState(() => _messages.add({'role': 'user', 'text': text}));
    final reply = await AiAnalysisService.askConsultant(
      text,
      latestAudit: widget.latestAudit,
      apiKey: widget.apiKey,
      provider: widget.provider,
    );
    if (!mounted) return;
    setState(() => _messages.add({'role': 'bot', 'text': reply}));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Consultor 5S')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                final isUser = m['role'] == 'user';
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: isUser ? AppColors.blue : AppColors.card,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(m['text'] ?? ''),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: InputDecoration(
                      hintText: 'Pergunte sobre Seiri, Seiton, prioridades...',
                      filled: true,
                      fillColor: AppColors.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RemindersScreen extends StatefulWidget {
  final List<AuditReminder> reminders;
  final Future<void> Function(List<AuditReminder>) onChanged;

  const RemindersScreen({
    super.key,
    required this.reminders,
    required this.onChanged,
  });

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  late List<AuditReminder> _list;

  @override
  void initState() {
    super.initState();
    _list = List.from(widget.reminders);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lembretes de Auditoria')),
      body: _list.isEmpty
          ? const Center(
              child: Text(
                'Os lembretes são agendados automaticamente ao finalizar cada auditoria.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _list.length,
              itemBuilder: (_, i) {
                final r = _list[i];
                return Card(
                  color: AppColors.card,
                  child: CheckboxListTile(
                    value: r.completed,
                    title: Text(r.title),
                    subtitle: Text(
                        '${r.area} • Agendado para ${formatDateBr(r.scheduledDate)}'),
                    onChanged: (v) async {
                      setState(() {
                        _list[i] = r.copyWith(completed: v ?? false);
                      });
                      await widget.onChanged(_list);
                    },
                  ),
                );
              },
            ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final String auditorName;
  final String apiKey;
  final String apiProvider;
  final Future<void> Function(String, String, String) onSave;

  const SettingsScreen({
    super.key,
    required this.auditorName,
    required this.apiKey,
    required this.apiProvider,
    required this.onSave,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _keyCtrl;
  late String _provider;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.auditorName);
    _keyCtrl = TextEditingController(text: widget.apiKey);
    _provider = widget.apiProvider;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Nome padrão do Auditor',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'IA Externa (Opcional — o app já funciona 100% offline):',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: _provider,
            isExpanded: true,
            items: const [
              DropdownMenuItem(value: 'openai', child: Text('OpenAI (GPT)')),
              DropdownMenuItem(value: 'gemini', child: Text('Google Gemini')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _provider = v);
            },
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _keyCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'API Key (deixe vazio para usar apenas motor local)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () async {
              await widget.onSave(
                _nameCtrl.text.trim().isEmpty
                    ? 'Auditor 5S'
                    : _nameCtrl.text.trim(),
                _keyCtrl.text.trim(),
                _provider,
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Salvar Configurações',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
