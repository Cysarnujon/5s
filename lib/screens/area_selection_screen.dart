import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/area_hierarchy_data.dart';
import '../models/audit_models.dart';
import '../widgets/five_s_widgets.dart';

class AreaSelectionScreen extends StatefulWidget {
  final AuditMode initialMode;
  final List<OrgCategory> customCategories;
  final String defaultResponsible;
  final Future<void> Function(List<OrgCategory>) onSaveCustomCategories;

  const AreaSelectionScreen({
    super.key,
    required this.initialMode,
    required this.customCategories,
    required this.defaultResponsible,
    required this.onSaveCustomCategories,
  });

  @override
  State<AreaSelectionScreen> createState() => _AreaSelectionScreenState();
}

class _AreaSelectionScreenState extends State<AreaSelectionScreen> {
  final _searchCtrl = TextEditingController();
  final _picker = ImagePicker();
  late List<OrgCategory> _customCategories;
  late String _selectedCategoryId;
  final Set<String> _expandedAreaIds = {};
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _customCategories = List.from(widget.customCategories);
    switch (widget.initialMode) {
      case AuditMode.pessoal:
        _selectedCategoryId = 'pessoal';
        break;
      case AuditMode.profissional:
        _selectedCategoryId = 'profissional';
        break;
      case AuditMode.personalizado:
        _selectedCategoryId = 'digital';
        break;
    }
  }

  @override
  void dispose() {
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

  void _openFiveSDirectly(
    OrgCategory category,
    AreaGroup area,
    String environment,
  ) {
    Navigator.pop(
      context,
      AreaSelectionResult(
        categoryId: category.id,
        categoryName: category.name,
        areaName: area.name,
        environmentName: environment,
        specificLocal: category.defaultLocal ?? '',
        responsible: (category.defaultResponsible?.isNotEmpty ?? false)
            ? category.defaultResponsible!
            : widget.defaultResponsible,
        description: category.description ?? '',
        beforePhotoPath: category.beforePhotoPath,
      ),
    );
  }

  Future<void> _openCreateCustomCategory() async {
    final catCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final envCtrl = TextEditingController();
    final localCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final respCtrl = TextEditingController(text: widget.defaultResponsible);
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
      await widget.onSaveCustomCategories(updated);
      if (!mounted) return;
      setState(() {
        _customCategories = updated;
        _selectedCategoryId = created.id;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.toLowerCase().trim();
    final current = _currentCategory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Áreas e Ambientes'),
        actions: [
          TextButton.icon(
            onPressed: _openCreateCustomCategory,
            icon: const Icon(Icons.add_circle_outline, color: AppColors.green),
            label: const Text(
              'Criar',
              style: TextStyle(color: AppColors.green),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Buscar ambiente (ex.: Quarto, Estoque, Celular...)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: q.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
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
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              children: [
                ..._allCategories.map((cat) {
                  final selected = cat.id == current.id;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategoryId = cat.id),
                    child: Container(
                      width: 148,
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: selected
                            ? cat.color.withValues(alpha: 0.25)
                            : AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? cat.color : AppColors.border,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Icon(cat.icon, color: cat.color, size: 18),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  cat.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            cat.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                GestureDetector(
                  onTap: _openCreateCustomCategory,
                  child: Container(
                    width: 150,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.purple.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.purple),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_circle, color: AppColors.purple),
                        SizedBox(height: 4),
                        Text(
                          'Criar minha própria categoria',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 10),
          Expanded(
            child: q.isNotEmpty
                ? _buildSearchResults(q)
                : _buildCategoryAreas(current),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryAreas(OrgCategory category) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: category.areas.length,
      itemBuilder: (_, idx) {
        final area = category.areas[idx];
        final isExpanded = _expandedAreaIds.contains(area.id);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(14),
                        bottomLeft: Radius.circular(14),
                      ),
                      onTap: () =>
                          _openFiveSDirectly(category, area, area.name),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor:
                                  category.color.withValues(alpha: 0.2),
                              child: Icon(category.icon,
                                  size: 18, color: category.color),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    area.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14),
                                  ),
                                  const SizedBox(height: 2),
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
                    padding: const EdgeInsets.all(14),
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
                      color: Colors.white,
                    ),
                    tooltip: isExpanded ? 'Recolher' : 'Expandir opções',
                  ),
                ],
              ),
              if (isExpanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: area.environments.map((env) {
                        return ActionChip(
                          backgroundColor: AppColors.surface,
                          side: BorderSide(
                              color: category.color.withValues(alpha: 0.5)),
                          label:
                              Text(env, style: const TextStyle(fontSize: 12)),
                          onPressed: () =>
                              _openFiveSDirectly(category, area, env),
                        );
                      }).toList(),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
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
                  leading: Icon(cat.icon, color: cat.color),
                  title: Text(env,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${cat.name} › ${area.name}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openFiveSDirectly(cat, area, env),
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
          'Nenhum ambiente encontrado.\nUse "Criar" no topo para cadastrar um novo.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    return ListView(padding: const EdgeInsets.all(14), children: matches);
  }
}
