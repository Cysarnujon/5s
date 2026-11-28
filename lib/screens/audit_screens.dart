import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/area_hierarchy_data.dart';
import '../models/audit_models.dart';
import '../services/export_service.dart';
import '../widgets/five_s_widgets.dart';
import 'sense_page_screen.dart';

class NewAuditScreen extends StatefulWidget {
  final AuditMode initialMode;
  final List<AuditTemplate> templates;
  final AuditTemplate initialTemplate;
  final String auditorName;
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
  late TextEditingController _areaCtrl;
  late TextEditingController _respCtrl;
  final _obsCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _picker = ImagePicker();

  late Map<String, QuestionScore> _answers;
  final List<QuestionTopic> _senseTopics = [];
  final List<SenseItemRecord> _itemRecords = [];
  late List<QuestionTopic> _availableInbox;
  late List<OrgCategory> _customCategories;
  late String _selectedCategoryId;
  final Set<String> _expandedAreaIds = {};
  String _searchQuery = '';
  int _tab = 0; // 0 = Áreas e Ambientes, 1 = 5 Sensos, 2 = Detalhes

  @override
  void initState() {
    super.initState();
    _template = widget.initialTemplate;
    _customCategories = List.from(widget.customCategories);
    _availableInbox = List.from(widget.inboxTopics);
    _respCtrl = TextEditingController(text: widget.auditorName);

    switch (widget.initialMode) {
      case AuditMode.pessoal:
        _selectedCategoryId = 'pessoal';
        _areaCtrl =
            TextEditingController(text: 'Pessoal › Casa e ambientes');
        break;
      case AuditMode.profissional:
        _selectedCategoryId = 'profissional';
        _areaCtrl =
            TextEditingController(text: 'Profissional › Produção / Escritório');
        break;
      case AuditMode.personalizado:
        _selectedCategoryId = 'digital';
        _areaCtrl = TextEditingController(text: 'Digital › Computador');
        break;
    }
    _initAnswers();
  }

  @override
  void dispose() {
    _areaCtrl.dispose();
    _respCtrl.dispose();
    _obsCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<OrgCategory> get _allCategories => [
        ...AreaHierarchyData.builtInCategories,
        ..._customCategories,
      ];

  OrgCategory get _currentCategory => _allCategories.firstWhere(
        (c) => c.id == _selectedCategoryId,
        orElse: () => _allCategories.first,
      );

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

  void _selectEnvironment(
    OrgCategory category,
    String environment,
  ) {
    final local = category.defaultLocal?.trim() ?? '';
    final formatted = local.isEmpty
        ? '${category.name} › $environment'
        : '${category.name} › $environment ($local)';
    setState(() {
      _areaCtrl.text = formatted;
      if ((category.defaultResponsible?.isNotEmpty ?? false)) {
        _respCtrl.text = category.defaultResponsible!;
      }
      _tab = 1; // Vai direto para a aba 5 Sensos
    });
  }

  Future<void> _openCreateCustomCategory() async {
    final catCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final envCtrl = TextEditingController();
    final localCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final respCtrl = TextEditingController(text: _respCtrl.text);
    String? beforePhoto;

    final created = await showDialog<OrgCategory>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Criar minha própria categoria'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: catCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nome da categoria *'),
                ),
                TextField(
                  controller: areaCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nome da área *'),
                ),
                TextField(
                  controller: envCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nome do ambiente *'),
                ),
                TextField(
                  controller: localCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Local específico'),
                ),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Descrição'),
                ),
                TextField(
                  controller: respCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Responsável pela auditoria'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final img = await _picker.pickImage(
                        source: ImageSource.camera, imageQuality: 70);
                    if (img != null) {
                      setDlg(() => beforePhoto = img.path);
                    }
                  },
                  icon: const Icon(Icons.camera_alt, size: 16),
                  label: Text(
                      beforePhoto == null ? 'Foto do antes' : 'Foto salva ✓'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.green),
              onPressed: () {
                if (catCtrl.text.trim().isEmpty ||
                    envCtrl.text.trim().isEmpty) {
                  return;
                }
                final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
                Navigator.pop(
                  ctx,
                  OrgCategory(
                    id: id,
                    name: catCtrl.text.trim(),
                    subtitle: descCtrl.text.trim().isEmpty
                        ? 'Categoria personalizada'
                        : descCtrl.text.trim(),
                    colorValue: 0xFF7B2CBF,
                    iconKey: 'other',
                    isCustom: true,
                    defaultLocal: localCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    defaultResponsible: respCtrl.text.trim(),
                    beforePhotoPath: beforePhoto,
                    areas: [
                      AreaGroup(
                        id: '${id}_area',
                        name: areaCtrl.text.trim().isEmpty
                            ? 'Área Personalizada'
                            : areaCtrl.text.trim(),
                        environments: [envCtrl.text.trim()],
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Salvar',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (created != null) {
      final updated = [..._customCategories, created];
      if (widget.onSaveCustomCategories != null) {
        await widget.onSaveCustomCategories!(updated);
      }
      if (!mounted) return;
      setState(() {
        _customCategories = updated;
        _selectedCategoryId = created.id;
      });
      _selectEnvironment(created, created.areas.first.environments.first);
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
          areaLabel: _areaCtrl.text.trim(),
          initialAnswers: initialCatAnswers,
          initialSenseTopics: initialCatTopics,
          initialItems: initialCatItems,
          inboxTopics: _availableInbox,
          defaultResponsible: _respCtrl.text.trim().isEmpty
              ? widget.auditorName
              : _respCtrl.text.trim(),
          onSendTopicToPlan: widget.onSendTopicToPlan == null
              ? null
              : (t) => widget.onSendTopicToPlan!(t, _areaCtrl.text.trim()),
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
      area: _areaCtrl.text.trim().isEmpty
          ? _template.areaDefault
          : _areaCtrl.text.trim(),
      auditor: _respCtrl.text.trim().isEmpty
          ? widget.auditorName
          : _respCtrl.text.trim(),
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

  Widget _topTabButton(int index, String label) {
    final active = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? AppColors.blue : AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? AppColors.blue : AppColors.border,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.bold : FontWeight.w500,
                  color: active ? Colors.white : Colors.white70,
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
    return Scaffold(
      appBar: AppBar(title: const Text('Nova Auditoria')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: [
                _topTabButton(0, 'Áreas e Ambientes'),
                const SizedBox(width: 6),
                _topTabButton(1, '5 Sensos'),
                const SizedBox(width: 6),
                _topTabButton(2, 'Detalhes'),
              ],
            ),
          ),
          Expanded(
            child: _tab == 0
                ? _buildAreasTab()
                : (_tab == 1 ? _buildFiveSTab() : _buildDetailsTab()),
          ),
        ],
      ),
    );
  }

  // ==================== ABA 0: ÁREAS E AMBIENTES ====================

  Widget _buildAreasTab() {
    final q = _searchQuery.toLowerCase().trim();
    final current = _currentCategory;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar ambiente (Quarto, Estoque...)',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: q.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.card,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: AppColors.purple),
                onPressed: _openCreateCustomCategory,
                icon: const Icon(Icons.add, color: Colors.white),
                tooltip: 'Criar minha própria categoria',
              ),
            ],
          ),
        ),
        SizedBox(
          height: 82,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            children: _allCategories.map((cat) {
              final selected = cat.id == current.id;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategoryId = cat.id),
                child: Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: selected
                        ? cat.color.withValues(alpha: 0.25)
                        : AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? cat.color : AppColors.border,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Icon(cat.icon, color: cat.color, size: 16),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              cat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        cat.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: q.isNotEmpty
              ? _buildSearchResults(q)
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  itemCount: current.areas.length,
                  itemBuilder: (_, idx) {
                    final area = current.areas[idx];
                    final isExpanded = _expandedAreaIds.contains(area.id);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
                                    bottomLeft: Radius.circular(12),
                                  ),
                                  onTap: () =>
                                      _selectEnvironment(current, area.name),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        12, 11, 6, 11),
                                    child: Row(
                                      children: [
                                        Icon(current.icon,
                                            size: 18, color: current.color),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                area.name,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13),
                                              ),
                                              Text(
                                                '${area.environments.length} opções • Toque para abrir 5S',
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors.textMuted),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedAreaIds.remove(area.id);
                                    } else {
                                      _expandedAreaIds.add(area.id);
                                    }
                                  });
                                },
                                icon: Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                ),
                              ),
                            ],
                          ),
                          if (isExpanded)
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 0, 12, 10),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: area.environments.map((env) {
                                    return ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: AppColors.surface,
                                      side: BorderSide(
                                          color: current.color
                                              .withValues(alpha: 0.5)),
                                      label: Text(env,
                                          style: const TextStyle(fontSize: 12)),
                                      onPressed: () =>
                                          _selectEnvironment(current, env),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSearchResults(String q) {
    final matches = <Widget>[];
    for (final cat in _allCategories) {
      for (final area in cat.areas) {
        for (final env in area.environments) {
          if (env.toLowerCase().contains(q) ||
              area.name.toLowerCase().contains(q) ||
              cat.name.toLowerCase().contains(q)) {
            matches.add(
              Card(
                color: AppColors.card,
                child: ListTile(
                  dense: true,
                  leading: Icon(cat.icon, color: cat.color, size: 20),
                  title: Text(env,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${cat.name} › ${area.name}',
                      style: const TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => _selectEnvironment(cat, env),
                ),
              ),
            );
          }
        }
      }
    }
    if (matches.isEmpty) {
      return const Center(
        child: Text(
          'Nenhum ambiente encontrado.\nToque no "+" ao lado da busca para criar.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    return ListView(padding: const EdgeInsets.all(14), children: matches);
  }

  // ==================== ABA 1: 5 SENSOS (COMPACTA) ====================

  Widget _buildFiveSTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      children: [
        InkWell(
          onTap: () => setState(() => _tab = 0),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
                    _areaCtrl.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                const Text(
                  'Trocar',
                  style: TextStyle(fontSize: 11, color: AppColors.blue),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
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
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: Text(
                infoParts,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 11),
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
        const SizedBox(height: 10),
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
                color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  // ==================== ABA 2: DETALHES ====================

  Widget _buildDetailsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text('Área / Local específico:',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: _areaCtrl,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.card,
            prefixIcon: const Icon(Icons.place),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Responsável pela auditoria:',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: _respCtrl,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.card,
            prefixIcon: const Icon(Icons.person),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Modelo de Checklist:',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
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
                .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                .toList(),
            onChanged: (id) {
              if (id == null) return;
              setState(() {
                _template = widget.templates.firstWhere((t) => t.id == id);
                _initAnswers();
                _senseTopics.clear();
                _itemRecords.clear();
              });
            },
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _obsCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Observações gerais (opcional)',
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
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
