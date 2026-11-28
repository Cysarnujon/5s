import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/sense_action_library.dart';
import '../models/audit_models.dart';
import '../widgets/five_s_widgets.dart';

class ExpandableActionBar extends StatefulWidget {
  final String title;
  final List<String> options;
  final List<String> highlightedOptions;
  final Set<String> selectedOptions;
  final bool customSelected;
  final String customText;
  final Color accentColor;
  final void Function(Set<String> selected, bool customSelected, String customText)
      onChanged;

  const ExpandableActionBar({
    super.key,
    required this.title,
    required this.options,
    this.highlightedOptions = const [],
    required this.selectedOptions,
    this.customSelected = false,
    this.customText = '',
    required this.accentColor,
    required this.onChanged,
  });

  @override
  State<ExpandableActionBar> createState() => _ExpandableActionBarState();
}

class _ExpandableActionBarState extends State<ExpandableActionBar> {
  bool _expanded = false;
  late TextEditingController _customCtrl;
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _customCtrl = TextEditingController(text: widget.customText);
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSelected =
        widget.selectedOptions.length + (widget.customSelected ? 1 : 0);
    final summaryText = totalSelected == 0
        ? 'Toque para abrir a lista e rolar as opções...'
        : [
            ...widget.selectedOptions,
            if (widget.customSelected && _customCtrl.text.trim().isNotEmpty)
              _customCtrl.text.trim(),
          ].join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _expanded ? widget.accentColor : AppColors.border,
                width: _expanded ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.playlist_add_check,
                    color: widget.accentColor, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        totalSelected == 0
                            ? widget.title
                            : '${widget.title} ($totalSelected)',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summaryText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: totalSelected == 0
                              ? AppColors.textMuted
                              : AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 6),
          Container(
            height: 230,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.accentColor.withValues(alpha: 0.6)),
            ),
            child: Scrollbar(
              controller: _scrollCtrl,
              thumbVisibility: true,
              child: ListView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  ...widget.options.map((opt) {
                    final checked = widget.selectedOptions.contains(opt);
                    final isHighlighted =
                        widget.highlightedOptions.contains(opt);
                    return CheckboxListTile(
                      dense: true,
                      value: checked,
                      activeColor: widget.accentColor,
                      title: Text(
                        isHighlighted ? '★ $opt' : opt,
                        style: TextStyle(
                          fontSize: 13,
                          color: isHighlighted
                              ? AppColors.yellow
                              : Colors.white,
                          fontWeight: isHighlighted
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      onChanged: (val) {
                        final next = Set<String>.from(widget.selectedOptions);
                        if (val ?? false) {
                          next.add(opt);
                        } else {
                          next.remove(opt);
                        }
                        widget.onChanged(
                            next, widget.customSelected, _customCtrl.text);
                      },
                    );
                  }),
                  CheckboxListTile(
                    dense: true,
                    value: widget.customSelected,
                    activeColor: AppColors.purple,
                    title: const Text(
                      'Outra ação (personalizada)',
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.w600),
                    ),
                    onChanged: (val) {
                      widget.onChanged(widget.selectedOptions, val ?? false,
                          _customCtrl.text);
                    },
                  ),
                ],
              ),
            ),
          ),
          if (widget.customSelected) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _customCtrl,
              onChanged: (txt) => widget.onChanged(
                  widget.selectedOptions, widget.customSelected, txt),
              decoration: InputDecoration(
                labelText: 'Digite sua ação personalizada',
                filled: true,
                fillColor: AppColors.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class SenseItemRegisterScreen extends StatefulWidget {
  final CategoryCriteria category;
  final SenseItemRecord? initialRecord;
  final String? prefillSituation;

  const SenseItemRegisterScreen({
    super.key,
    required this.category,
    this.initialRecord,
    this.prefillSituation,
  });

  @override
  State<SenseItemRegisterScreen> createState() =>
      _SenseItemRegisterScreenState();
}

class _SenseItemRegisterScreenState extends State<SenseItemRegisterScreen> {
  late TextEditingController _itemCtrl;
  late TextEditingController _obsCtrl;
  late TextEditingController _decisionCtrl;
  late TextEditingController _executionCtrl;
  late TextEditingController _verificationCtrl;
  late Map<String, TextEditingController> _extraCtrls;

  late Set<String> _selectedOptions;
  bool _customSelected = false;
  String _customText = '';
  late DateTime _deadline;
  late SmartRecognition _recognition;

  @override
  void initState() {
    super.initState();
    final init = widget.initialRecord;
    final initialText =
        init?.itemIdentified ?? widget.prefillSituation ?? '';

    _itemCtrl = TextEditingController(text: initialText);
    _obsCtrl = TextEditingController(text: init?.observation ?? '');
    _decisionCtrl = TextEditingController(text: init?.decision ?? '');
    _executionCtrl = TextEditingController(text: init?.execution ?? '');
    _verificationCtrl =
        TextEditingController(text: init?.verification ?? '');

    _extraCtrls = {};
    for (final label in SenseActionLibrary.extraFieldLabels(widget.category.id)) {
      _extraCtrls[label] =
          TextEditingController(text: init?.extraFields[label] ?? '');
    }

    _selectedOptions = Set<String>.from(init?.selectedActions ?? []);
    _customText = init?.customAction ?? '';
    _customSelected = _customText.isNotEmpty;
    _deadline = init?.deadlineDate ??
        DateTime.now().add(const Duration(days: 5));

    _recognition = SenseActionLibrary.recognizeSituation(
      initialText,
      forcedCategoryId: widget.category.id,
    );
  }

  @override
  void dispose() {
    _itemCtrl.dispose();
    _obsCtrl.dispose();
    _decisionCtrl.dispose();
    _executionCtrl.dispose();
    _verificationCtrl.dispose();
    for (final c in _extraCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSituationChanged(String value) {
    setState(() {
      _recognition = SenseActionLibrary.recognizeSituation(
        value,
        forcedCategoryId: widget.category.id,
      );
    });
  }

  void _autoFillStageTwo() {
    setState(() {
      if (_selectedOptions.isNotEmpty) {
        _decisionCtrl.text = _selectedOptions.join(' / ');
      } else {
        _decisionCtrl.text = _recognition.suggestedDecision;
      }
      _executionCtrl.text = _recognition.suggestedExecution;
      _verificationCtrl.text = _recognition.suggestedVerification;
    });
  }

  SenseItemRecord _buildRecord() {
    final extras = <String, String>{};
    for (final entry in _extraCtrls.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        extras[entry.key] = entry.value.text.trim();
      }
    }

    return SenseItemRecord(
      id: widget.initialRecord?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      categoryId: widget.category.id,
      senseName: '${widget.category.code} – ${widget.category.name}',
      itemIdentified: _itemCtrl.text.trim(),
      extraFields: extras,
      selectedActions: _selectedOptions.toList(),
      customAction: _customSelected ? _customText.trim() : '',
      observation: _obsCtrl.text.trim(),
      smartTip: _recognition.smartTip,
      decision: _decisionCtrl.text.trim().isEmpty
          ? (_selectedOptions.isNotEmpty
              ? _selectedOptions.join(', ')
              : _recognition.suggestedDecision)
          : _decisionCtrl.text.trim(),
      execution: _executionCtrl.text.trim().isEmpty
          ? _recognition.suggestedExecution
          : _executionCtrl.text.trim(),
      deadlineDate: _deadline,
      verification: _verificationCtrl.text.trim().isEmpty
          ? _recognition.suggestedVerification
          : _verificationCtrl.text.trim(),
    );
  }

  Future<void> _copySummary() async {
    if (_itemCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Digite o item ou situação primeiro.')),
      );
      return;
    }
    await Clipboard.setData(
        ClipboardData(text: _buildRecord().toReadableSummary()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Registro e ações copiados!'),
        backgroundColor: AppColors.green,
      ),
    );
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _deadline = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = SenseActionLibrary.optionsFor(widget.category.id);
    final itemLabel = SenseActionLibrary.itemFieldLabel(widget.category.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Registro do Senso')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.category.color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.category.color),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  SenseActionLibrary.senseTitle(widget.category.id),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  SenseActionLibrary.senseObjective(widget.category.id),
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _itemCtrl,
            onChanged: _onSituationChanged,
            decoration: InputDecoration(
              labelText: itemLabel,
              hintText: 'Ex.: Camisas que não uso mais',
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ..._extraCtrls.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: e.value,
                decoration: InputDecoration(
                  labelText: e.key,
                  filled: true,
                  fillColor: AppColors.card,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.blue.withValues(alpha: 0.5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.auto_awesome, color: AppColors.blue, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sugestão inteligente',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.blue,
                            fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(_recognition.smartTip,
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'O QUE DESEJA FAZER COM ESSE ITEM?',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          ExpandableActionBar(
            title: 'Selecionar ação(ões)',
            options: options,
            highlightedOptions: _recognition.highlightedOptions,
            selectedOptions: _selectedOptions,
            customSelected: _customSelected,
            customText: _customText,
            accentColor: widget.category.color,
            onChanged: (sel, custSel, custTxt) {
              setState(() {
                _selectedOptions = sel;
                _customSelected = custSel;
                _customText = custTxt;
              });
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _obsCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'OBSERVAÇÕES',
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _copySummary,
            icon: const Icon(Icons.copy),
            label: const Text('Copiar registro e ações'),
          ),
          const SizedBox(height: 16),
          Container(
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
                    const Expanded(
                      child: Text(
                        'Etapa 2: O que fazer → Como → Quando → Acompanhar',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _autoFillStageTwo,
                      icon: const Icon(Icons.auto_fix_high, size: 16),
                      label: const Text('Sugerir'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _decisionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Decisão (O que fazer)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _executionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Execução (Como fazer)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: _pickDeadline,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Prazo (Quando fazer)',
                      isDense: true,
                      suffixIcon: Icon(Icons.calendar_today, size: 18),
                    ),
                    child: Text(formatDateBr(_deadline)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _verificationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Verificação (Acompanhar resultado)',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              if (_itemCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Preencha o campo "$itemLabel" antes de salvar.'),
                  ),
                );
                return;
              }
              Navigator.pop(context, _buildRecord());
            },
            icon: const Icon(Icons.save, color: Colors.white),
            label: const Text(
              'Salvar Registro e Ações',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class WhatCanIDoScreen extends StatefulWidget {
  final Future<void> Function(SenseItemRecord) onCreateAction;
  final String? initialSituation;

  const WhatCanIDoScreen({
    super.key,
    required this.onCreateAction,
    this.initialSituation,
  });

  @override
  State<WhatCanIDoScreen> createState() => _WhatCanIDoScreenState();
}

class _WhatCanIDoScreenState extends State<WhatCanIDoScreen> {
  final _ctrl = TextEditingController();
  SmartRecognition? _result;

  final _quickExamples = const [
    'Tenho objetos acumulados',
    'Meu estoque está desorganizado',
    'Não consigo manter a limpeza',
    'Os funcionários não seguem os padrões',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSituation != null &&
        widget.initialSituation!.trim().isNotEmpty) {
      _ctrl.text = widget.initialSituation!.trim();
      _result = SenseActionLibrary.recognizeSituation(_ctrl.text);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _analyze([String? forcedText]) {
    final text = (forcedText ?? _ctrl.text).trim();
    if (text.isEmpty) return;
    setState(() {
      _ctrl.text = text;
      _result = SenseActionLibrary.recognizeSituation(text);
    });
  }

  Future<void> _convertToPlan() async {
    final res = _result;
    if (res == null) return;
    final defaultCats = defaultFiveSCategories(isPersonal: false);
    final cat = defaultCats.firstWhere(
      (c) => c.id == res.categoryId,
      orElse: () => defaultCats.first,
    );

    final saved = await Navigator.push<SenseItemRecord>(
      context,
      MaterialPageRoute(
        builder: (_) => SenseItemRegisterScreen(
          category: cat,
          prefillSituation: _ctrl.text.trim(),
        ),
      ),
    );

    if (saved != null) {
      await widget.onCreateAction(saved);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ação adicionada ao seu Plano de Ação!'),
          backgroundColor: AppColors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('O que posso fazer?')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Descreva qualquer situação ou problema e a IA identifica o senso 5S e sugere solução, prevenção e acompanhamento:',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Ex.: Meu estoque está desorganizado...',
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _quickExamples
                .map(
                  (e) => ActionChip(
                    label: Text(e, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _analyze(e),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blue,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _analyze,
            icon: const Icon(Icons.auto_awesome, color: Colors.white),
            label: const Text(
              'Analisar Situação',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          if (res != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.blue),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Senso relacionado: ${SenseActionLibrary.senseTitle(res.categoryId)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.blue),
                  ),
                  const SizedBox(height: 8),
                  Text(res.smartTip),
                  const SizedBox(height: 12),
                  const Text('Opções recomendadas:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  ...res.highlightedOptions.map((o) => Text('• $o')),
                  const SizedBox(height: 12),
                  Text('Solução: ${res.suggestedDecision}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('Como executar: ${res.suggestedExecution}'),
                  const SizedBox(height: 4),
                  Text('Prevenção: ${res.preventionTip}'),
                  const SizedBox(height: 4),
                  Text('Acompanhamento: ${res.suggestedVerification}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.green,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _convertToPlan,
              icon: const Icon(Icons.playlist_add, color: Colors.white),
              label: const Text(
                'Personalizar Opções e Criar Plano de Ação',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
