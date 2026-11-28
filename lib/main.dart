import 'package:flutter/material.dart';
import 'data/area_hierarchy_data.dart';
import 'data/sense_action_library.dart';
import 'models/audit_models.dart';
import 'screens/area_selection_screen.dart';
import 'screens/audit_screens.dart';
import 'screens/extra_screens.dart';
import 'screens/item_action_screens.dart';
import 'screens/sense_page_screen.dart';
import 'services/ai_analysis_service.dart';
import 'services/export_service.dart';
import 'services/storage_service.dart';
import 'widgets/five_s_widgets.dart';

void main() {
  runApp(const Auditoria5SApp());
}

class Auditoria5SApp extends StatelessWidget {
  const Auditoria5SApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Auditoria 5S',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.bg,
        cardColor: AppColors.card,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          elevation: 0,
          centerTitle: false,
        ),
        colorScheme: const ColorScheme.dark(
          primary: AppColors.blue,
          secondary: AppColors.green,
          surface: AppColors.surface,
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _storage = StorageService();
  final _inboxCtrl = TextEditingController();
  int _tabIndex = 0;

  List<AuditRecord> _audits = [];
  List<AuditTemplate> _templates = defaultTemplates();
  List<ActionTask> _tasks = [];
  List<AuditReminder> _reminders = [];
  List<OrgCategory> _customCategories = [];
  List<QuestionTopic> _inboxTopics = [];
  String _auditorName = 'Auditor 5S';
  String _apiKey = '';
  String _apiProvider = 'openai';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _inboxCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final audits = await _storage.loadAudits();
    final templates = await _storage.loadTemplates();
    final tasks = await _storage.loadTasks();
    final reminders = await _storage.loadReminders();
    final customCats = await _storage.loadCustomCategories();
    final inbox = await _storage.loadInboxTopics();
    final settings = await _storage.loadSettings();

    if (!mounted) return;
    setState(() {
      _audits = audits;
      _templates = templates;
      _tasks = tasks;
      _reminders = reminders;
      _customCategories = customCats;
      _inboxTopics = inbox;
      _auditorName = settings['auditorName'] ?? 'Auditor 5S';
      _apiKey = settings['apiKey'] ?? '';
      _apiProvider = settings['apiProvider'] ?? 'openai';
      _loading = false;
    });
  }

  Future<void> _addInboxTopic() async {
    final text = _inboxCtrl.text.trim();
    if (text.isEmpty) return;
    _inboxCtrl.clear();
    final detected = SenseActionLibrary.detectSenseId(text);
    final updated = [
      QuestionTopic(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: text,
        categoryId: detected,
      ),
      ..._inboxTopics,
    ];
    await _storage.saveInboxTopics(updated);
    if (mounted) {
      setState(() => _inboxTopics = updated);
    }
  }

  Future<void> _removeInboxTopicsByIds(List<String> ids) async {
    final updated = _inboxTopics.where((t) => !ids.contains(t.id)).toList();
    await _storage.saveInboxTopics(updated);
    if (mounted) setState(() => _inboxTopics = updated);
  }

  Future<void> _sendTopicDirectlyToPlan(
    QuestionTopic topic,
    String area,
  ) async {
    final actionsText =
        topic.actions.isEmpty ? '' : ' → ${topic.actions.join(", ")}';
    final senseLabel =
        topic.categoryId.isEmpty ? '5S' : topic.categoryId.toUpperCase();
    final task = ActionTask(
      id: 'topic_${DateTime.now().microsecondsSinceEpoch}',
      auditId: 'topic',
      area: area.isEmpty ? 'Caixa de Entrada' : area,
      title: '[$senseLabel] ${topic.title}$actionsText',
      priority: 'Alta',
      responsible: _auditorName,
      dueDate: DateTime.now().add(const Duration(days: 5)),
    );
    final updated = [task, ..._tasks];
    await _storage.saveTasks(updated);
    if (mounted) setState(() => _tasks = updated);
  }

  Future<void> _routeInboxTopicToSenseRegister(int index) async {
    final topic = _inboxTopics[index];
    final cats = defaultFiveSCategories(isPersonal: false);
    final pickedCat = await showDialog<CategoryCriteria>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Direcionar para qual Senso?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: cats
              .map(
                (c) => ListTile(
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: c.color,
                    child: Text(c.code.substring(0, 2).toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 10)),
                  ),
                  title: Text('${c.code} – ${c.name}'),
                  onTap: () => Navigator.pop(ctx, c),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (pickedCat == null || !mounted) return;

    final saved = await Navigator.push<SenseItemRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => SenseItemRegisterScreen(
          category: pickedCat,
          prefillSituation: topic.title,
        ),
      ),
    );

    if (saved != null) {
      await _addSingleItemAction(saved);
      await _removeInboxTopicsByIds([topic.id]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tópico direcionado para o Plano de Ação!'),
            backgroundColor: AppColors.green,
          ),
        );
      }
    }
  }

  Future<void> _openInboxModal() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.inbox, color: AppColors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Caixa de Entrada de Tópicos (${_inboxTopics.length})',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inboxCtrl,
                        onSubmitted: (_) async {
                          await _addInboxTopic();
                          setSheet(() {});
                        },
                        decoration: InputDecoration(
                          hintText: 'Anote algo rápido para direcionar depois...',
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
                          backgroundColor: AppColors.blue),
                      onPressed: () async {
                        await _addInboxTopic();
                        setSheet(() {});
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_inboxTopics.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'Sua caixa de entrada está vazia.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _inboxTopics.length,
                      itemBuilder: (_, idx) {
                        final t = _inboxTopics[idx];
                        return Card(
                          color: AppColors.card,
                          child: ListTile(
                            dense: true,
                            title: Text(t.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              t.actions.isEmpty
                                  ? 'Toque nos 3 pontinhos (⋮) para direcionar'
                                  : 'Ações: ${t.actions.join(", ")}',
                              style: TextStyle(
                                fontSize: 11,
                                color: t.actions.isEmpty
                                    ? AppColors.textMuted
                                    : AppColors.green,
                              ),
                            ),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, size: 20),
                              color: AppColors.surface,
                              onSelected: (choice) async {
                                if (choice == 'actions') {
                                  final catId = t.categoryId.isEmpty
                                      ? SenseActionLibrary.detectSenseId(t.title)
                                      : t.categoryId;
                                  final updatedTopic =
                                      await showTopicActionsSheet(
                                    context: context,
                                    categoryId: catId,
                                    accentColor: AppColors.blue,
                                    topic: t,
                                  );
                                  if (updatedTopic != null) {
                                    final list = List<QuestionTopic>.from(
                                        _inboxTopics);
                                    list[idx] = updatedTopic;
                                    await _storage.saveInboxTopics(list);
                                    if (mounted) {
                                      setState(() => _inboxTopics = list);
                                    }
                                    setSheet(() {});
                                  }
                                } else if (choice == 'what') {
                                  Navigator.pop(ctx);
                                  _openWhatCanIDo(initialSituation: t.title);
                                } else if (choice == 'sense') {
                                  Navigator.pop(ctx);
                                  await _routeInboxTopicToSenseRegister(idx);
                                } else if (choice == 'plan') {
                                  await _sendTopicDirectlyToPlan(
                                      t, 'Caixa de Entrada');
                                  await _removeInboxTopicsByIds([t.id]);
                                  setSheet(() {});
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Tópico enviado para o Plano de Ação!'),
                                        backgroundColor: AppColors.green,
                                      ),
                                    );
                                  }
                                } else if (choice == 'delete') {
                                  await _removeInboxTopicsByIds([t.id]);
                                  setSheet(() {});
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'actions',
                                  child: Text('Escolher sugestões e ações'),
                                ),
                                PopupMenuItem(
                                  value: 'sense',
                                  child: Text('Direcionar para um Senso 5S'),
                                ),
                                PopupMenuItem(
                                  value: 'what',
                                  child: Text('Analisar em "O que posso fazer?"'),
                                ),
                                PopupMenuItem(
                                  value: 'plan',
                                  child: Text('Enviar para Plano de Ação'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Excluir'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startNewAudit(AuditMode mode) async {
    final selection = await Navigator.push<AreaSelectionResult>(
      context,
      MaterialPageRoute(
        builder: (_) => AreaSelectionScreen(
          initialMode: mode,
          customCategories: _customCategories,
          defaultResponsible: _auditorName,
          onSaveCustomCategories: (updated) async {
            await _storage.saveCustomCategories(updated);
            if (mounted) {
              setState(() => _customCategories = updated);
            }
          },
        ),
      ),
    );

    if (selection == null || !mounted) return;

    final effectiveMode = selection.categoryId == 'pessoal'
        ? AuditMode.pessoal
        : (selection.categoryId == 'profissional'
            ? AuditMode.profissional
            : mode);

    final matching = _templates
        .where((t) => t.mode == effectiveMode && t.framework == '5S')
        .toList();
    final selectedTemplate =
        matching.isNotEmpty ? matching.first : _templates.first;

    final result = await Navigator.push<AuditRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => NewAuditScreen(
          initialMode: effectiveMode,
          templates: _templates,
          initialTemplate: selectedTemplate,
          auditorName: selection.responsible.isNotEmpty
              ? selection.responsible
              : _auditorName,
          initialArea: selection.formattedAreaTitle,
          initialDescription: selection.description,
          customCategories: _customCategories,
          onSaveCustomCategories: (updated) async {
            await _storage.saveCustomCategories(updated);
            if (mounted) {
              setState(() => _customCategories = updated);
            }
          },
          inboxTopics: _inboxTopics,
          onConsumeInboxTopics: _removeInboxTopicsByIds,
          onSendTopicToPlan: _sendTopicDirectlyToPlan,
        ),
      ),
    );

    if (result != null) {
      final analysis = await AiAnalysisService.analyzeAudit(
        result,
        apiKey: _apiKey,
        provider: _apiProvider,
      );
      final withAnalysis = result.copyWith(analysis: analysis);
      final updated = [withAnalysis, ..._audits];
      await _storage.saveAudits(updated);

      final reminder = AuditReminder(
        id: 'rem_${withAnalysis.id}',
        title: 'Reavaliar ${withAnalysis.area}',
        area: withAnalysis.area,
        scheduledDate:
            DateTime.now().add(Duration(days: analysis.nextAuditDays)),
      );
      final updatedRem = [reminder, ..._reminders];
      await _storage.saveReminders(updatedRem);

      if (!mounted) return;
      setState(() {
        _audits = updated;
        _reminders = updatedRem;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AuditResultScreen(
            audit: withAnalysis,
            onGeneratePlan: () => _createActionPlan(withAnalysis),
          ),
        ),
      );
    }
  }

  Future<void> _createActionPlan(AuditRecord audit) async {
    final generated = AiAnalysisService.generateActionPlan(audit);
    final updated = [...generated, ..._tasks];
    await _storage.saveTasks(updated);
    if (!mounted) return;
    setState(() => _tasks = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            '${generated.length} tarefas adicionadas ao Plano de Ação!'),
        backgroundColor: AppColors.green,
      ),
    );
  }

  Future<void> _addSingleItemAction(SenseItemRecord item) async {
    final task = ActionTask(
      id: 'quick_${item.id}',
      auditId: 'quick',
      area: 'Ação Rápida 5S',
      title:
          '[${item.senseName}] ${item.itemIdentified}: ${item.decision} (${item.execution})',
      priority: 'Alta',
      responsible: _auditorName,
      dueDate: item.deadlineDate,
    );
    final updated = [task, ..._tasks];
    await _storage.saveTasks(updated);
    if (mounted) setState(() => _tasks = updated);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final pages = [
      _buildHomePage(),
      _buildAuditsPage(),
      _buildReportsPage(),
      _buildMorePage(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_tabIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.blue,
        unselectedItemColor: AppColors.textMuted,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment_turned_in), label: 'Auditorias'),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart), label: 'Relatórios'),
          BottomNavigationBarItem(
              icon: Icon(Icons.grid_view), label: 'Mais'),
        ],
      ),
    );
  }

  Widget _buildHomePage() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            children: [
              const SizedBox(height: 12),
              const Center(child: FiveSRingLogo(size: 76)),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Auditoria 5S',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
              ),
              const Center(
                child: Text(
                  'Avalie • Analise • Melhore',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Escolha o modo de uso:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _modeButton(
                icon: Icons.person,
                mode: AuditMode.pessoal,
                onTap: () => _startNewAudit(AuditMode.pessoal),
              ),
              const SizedBox(height: 12),
              _modeButton(
                icon: Icons.work,
                mode: AuditMode.profissional,
                onTap: () => _startNewAudit(AuditMode.profissional),
              ),
              const SizedBox(height: 12),
              _modeButton(
                icon: Icons.tune,
                mode: AuditMode.personalizado,
                onTap: () => _startNewAudit(AuditMode.personalizado),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              InkWell(
                onTap: _openInboxModal,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Badge(
                    isLabelVisible: _inboxTopics.isNotEmpty,
                    label: Text('${_inboxTopics.length}'),
                    child: const Icon(
                      Icons.inbox,
                      color: AppColors.blue,
                      size: 26,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => _openWhatCanIDo(),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.help_outline,
                    color: AppColors.yellow,
                    size: 26,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _modeButton({
    required IconData icon,
    required AuditMode mode,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [mode.color, mode.color.withValues(alpha: 0.78)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, size: 32, color: Colors.white),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode.label,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                  Text(
                    mode.subtitle,
                    style: const TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.blue),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
        onTap: onTap,
      ),
    );
  }

  Widget _buildAuditsPage() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Histórico de Auditorias',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green),
                onPressed: () => _startNewAudit(AuditMode.profissional),
                icon: const Icon(Icons.add, color: Colors.white),
                label:
                    const Text('Nova', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _audits.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhuma auditoria realizada ainda.\nToque em "Nova" ou escolha um modo no Início.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _audits.length,
                  itemBuilder: (_, i) {
                    final a = _audits[i];
                    return Card(
                      color: AppColors.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: a.mode.color,
                          child: Text(
                            '${a.overallPercent.round()}%',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(a.area,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${a.mode.label} • ${formatDateBr(a.createdAt)}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AuditResultScreen(
                              audit: a,
                              onGeneratePlan: () => _createActionPlan(a),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildReportsPage() {
    final avg = _audits.isEmpty
        ? 0.0
        : _audits.map((e) => e.overallPercent).reduce((a, b) => a + b) /
            _audits.length;
    final doneTasks =
        _tasks.where((t) => t.status == TaskStatus.concluida).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Indicadores e Relatórios',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child:
                  _kpiCard('Média Geral', '${avg.round()}%', AppColors.green),
            ),
            const SizedBox(width: 10),
            Expanded(
              child:
                  _kpiCard('Auditorias', '${_audits.length}', AppColors.blue),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                  'Ações Feitas', '$doneTasks/${_tasks.length}', AppColors.purple),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Evolução da Conformidade',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 14),
              EvolutionChart(audits: _audits),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_audits.length >= 2)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blue,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CompareAuditsScreen(audits: _audits),
              ),
            ),
            icon: const Icon(Icons.compare_arrows, color: Colors.white),
            label: const Text('Comparar Auditorias (Antes x Depois)',
                style: TextStyle(color: Colors.white)),
          ),
        if (_audits.isNotEmpty) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => ExportService.exportAuditPdf(_audits.first),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Exportar Última Auditoria em PDF'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => ExportService.exportAuditExcelCsv(_audits.first),
            icon: const Icon(Icons.table_chart),
            label: const Text('Exportar Última Auditoria para Excel (CSV)'),
          ),
        ],
      ],
    );
  }

  Widget _kpiCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _buildMorePage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Módulos e Ferramentas',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        _menuTile(
          icon: Icons.lightbulb,
          title: 'O que posso fazer? (IA)',
          onTap: () => _openWhatCanIDo(),
        ),
        _menuTile(
          icon: Icons.checklist_rtl,
          title: 'Planos de Ação (${_tasks.length})',
          onTap: _openActionPlans,
        ),
        _menuTile(
          icon: Icons.layers,
          title: 'Modelos Personalizados (${_templates.length})',
          onTap: _openTemplates,
        ),
        _menuTile(
          icon: Icons.smart_toy,
          title: 'Consultor 5S (IA)',
          onTap: _openConsultant,
        ),
        _menuTile(
          icon: Icons.notifications_active,
          title: 'Lembretes de Auditoria (${_reminders.length})',
          onTap: _openReminders,
        ),
        _menuTile(
          icon: Icons.settings,
          title: 'Configurações e Chave de IA',
          onTap: _openSettings,
        ),
      ],
    );
  }

  void _openWhatCanIDo({String? initialSituation}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WhatCanIDoScreen(
          onCreateAction: _addSingleItemAction,
          initialSituation: initialSituation,
        ),
      ),
    );
  }

  void _openActionPlans() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ActionPlanScreen(
          tasks: _tasks,
          onChanged: (updated) async {
            await _storage.saveTasks(updated);
            if (mounted) setState(() => _tasks = updated);
          },
        ),
      ),
    );
  }

  void _openTemplates() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TemplatesScreen(
          templates: _templates,
          onChanged: (updated) async {
            await _storage.saveTemplates(updated);
            if (mounted) setState(() => _templates = updated);
          },
        ),
      ),
    );
  }

  void _openConsultant() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConsultantScreen(
          latestAudit: _audits.isNotEmpty ? _audits.first : null,
          apiKey: _apiKey,
          provider: _apiProvider,
        ),
      ),
    );
  }

  void _openReminders() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RemindersScreen(
          reminders: _reminders,
          onChanged: (updated) async {
            await _storage.saveReminders(updated);
            if (mounted) setState(() => _reminders = updated);
          },
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          auditorName: _auditorName,
          apiKey: _apiKey,
          apiProvider: _apiProvider,
          onSave: (name, key, provider) async {
            await _storage.saveSettings(
              auditorName: name,
              apiKey: key,
              apiProvider: provider,
            );
            if (mounted) {
              setState(() {
                _auditorName = name;
                _apiKey = key;
                _apiProvider = provider;
              });
            }
          },
        ),
      ),
    );
  }
}
