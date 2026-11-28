import 'package:flutter/material.dart';

enum AuditMode { pessoal, profissional, personalizado }

extension AuditModeExt on AuditMode {
  String get label {
    switch (this) {
      case AuditMode.pessoal:
        return 'Uso Pessoal';
      case AuditMode.profissional:
        return 'Uso Profissional';
      case AuditMode.personalizado:
        return 'Outro / Personalizado';
    }
  }

  String get subtitle {
    switch (this) {
      case AuditMode.pessoal:
        return 'Sua casa, estudos, rotina...';
      case AuditMode.profissional:
        return 'Empresa, equipe, setor...';
      case AuditMode.personalizado:
        return 'Personalizado para suas necessidades';
    }
  }

  Color get color {
    switch (this) {
      case AuditMode.pessoal:
        return const Color(0xFF1D84F2);
      case AuditMode.profissional:
        return const Color(0xFF1DB954);
      case AuditMode.personalizado:
        return const Color(0xFF7B2CBF);
    }
  }
}

class AuditQuestion {
  final String id;
  final String text;
  final double weight;

  const AuditQuestion({
    required this.id,
    required this.text,
    this.weight = 1.0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'weight': weight,
      };

  factory AuditQuestion.fromJson(Map<String, dynamic> json) => AuditQuestion(
        id: json['id'] as String,
        text: json['text'] as String,
        weight: (json['weight'] as num?)?.toDouble() ?? 1.0,
      );
}

class CategoryCriteria {
  final String id;
  final String code;
  final String name;
  final String subtitle;
  final int colorValue;
  final double weight;
  final List<AuditQuestion> questions;

  const CategoryCriteria({
    required this.id,
    required this.code,
    required this.name,
    required this.subtitle,
    required this.colorValue,
    this.weight = 1.0,
    required this.questions,
  });

  Color get color => Color(colorValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'subtitle': subtitle,
        'colorValue': colorValue,
        'weight': weight,
        'questions': questions.map((q) => q.toJson()).toList(),
      };

  factory CategoryCriteria.fromJson(Map<String, dynamic> json) =>
      CategoryCriteria(
        id: json['id'] as String,
        code: json['code'] as String,
        name: json['name'] as String,
        subtitle: json['subtitle'] as String,
        colorValue: json['colorValue'] as int,
        weight: (json['weight'] as num?)?.toDouble() ?? 1.0,
        questions: (json['questions'] as List<dynamic>)
            .map((e) => AuditQuestion.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AuditTemplate {
  final String id;
  final String name;
  final String areaDefault;
  final AuditMode mode;
  final String framework;
  final List<CategoryCriteria> categories;

  const AuditTemplate({
    required this.id,
    required this.name,
    required this.areaDefault,
    required this.mode,
    this.framework = '5S',
    required this.categories,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'areaDefault': areaDefault,
        'mode': mode.name,
        'framework': framework,
        'categories': categories.map((c) => c.toJson()).toList(),
      };

  factory AuditTemplate.fromJson(Map<String, dynamic> json) => AuditTemplate(
        id: json['id'] as String,
        name: json['name'] as String,
        areaDefault: json['areaDefault'] as String,
        mode: AuditMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => AuditMode.personalizado,
        ),
        framework: (json['framework'] as String?) ?? '5S',
        categories: (json['categories'] as List<dynamic>)
            .map((e) => CategoryCriteria.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class QuestionScore {
  final String questionId;
  final String categoryId;
  final String questionText;
  final int score;
  final double weight;
  final String observation;
  final bool hasRecordedProblem;
  final String? photoPath;

  const QuestionScore({
    required this.questionId,
    required this.categoryId,
    required this.questionText,
    required this.score,
    this.weight = 1.0,
    this.observation = '',
    this.hasRecordedProblem = false,
    this.photoPath,
  });

  QuestionScore copyWith({
    int? score,
    String? observation,
    bool? hasRecordedProblem,
    String? photoPath,
  }) {
    return QuestionScore(
      questionId: questionId,
      categoryId: categoryId,
      questionText: questionText,
      score: score ?? this.score,
      weight: weight,
      observation: observation ?? this.observation,
      hasRecordedProblem: hasRecordedProblem ?? this.hasRecordedProblem,
      photoPath: photoPath ?? this.photoPath,
    );
  }

  Map<String, dynamic> toJson() => {
        'questionId': questionId,
        'categoryId': categoryId,
        'questionText': questionText,
        'score': score,
        'weight': weight,
        'observation': observation,
        'hasRecordedProblem': hasRecordedProblem,
        'photoPath': photoPath,
      };

  factory QuestionScore.fromJson(Map<String, dynamic> json) => QuestionScore(
        questionId: json['questionId'] as String,
        categoryId: json['categoryId'] as String,
        questionText: json['questionText'] as String,
        score: json['score'] as int,
        weight: (json['weight'] as num?)?.toDouble() ?? 1.0,
        observation: (json['observation'] as String?) ?? '',
        hasRecordedProblem: (json['hasRecordedProblem'] as bool?) ?? false,
        photoPath: json['photoPath'] as String?,
      );
}

class SenseItemRecord {
  final String id;
  final String categoryId;
  final String senseName;
  final String itemIdentified;
  final List<String> selectedActions;
  final String customAction;
  final String observation;
  final String smartTip;
  final String decision;
  final String execution;
  final DateTime deadlineDate;
  final String verification;

  const SenseItemRecord({
    required this.id,
    required this.categoryId,
    required this.senseName,
    required this.itemIdentified,
    required this.selectedActions,
    this.customAction = '',
    this.observation = '',
    this.smartTip = '',
    this.decision = '',
    this.execution = '',
    required this.deadlineDate,
    this.verification = '',
  });

  List<String> get allChosenActions {
    final list = List<String>.from(selectedActions);
    if (customAction.trim().isNotEmpty) {
      list.add(customAction.trim());
    }
    return list;
  }

  String toReadableSummary() {
    final actionsText =
        allChosenActions.isEmpty ? 'Nenhuma selecionada' : allChosenActions.join(', ');
    return '''
SENSO: $senseName
IDENTIFICAÇÃO: $itemIdentified
AÇÕES ESCOLHIDAS: $actionsText
OBSERVAÇÃO: ${observation.isEmpty ? '-' : observation}
DECISÃO (O que fazer): ${decision.isEmpty ? '-' : decision}
EXECUÇÃO (Como fazer): ${execution.isEmpty ? '-' : execution}
PRAZO (Quando fazer): ${formatDateBr(deadlineDate)}
VERIFICAÇÃO (Acompanhar): ${verification.isEmpty ? '-' : verification}
'''.trim();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'senseName': senseName,
        'itemIdentified': itemIdentified,
        'selectedActions': selectedActions,
        'customAction': customAction,
        'observation': observation,
        'smartTip': smartTip,
        'decision': decision,
        'execution': execution,
        'deadlineDate': deadlineDate.toIso8601String(),
        'verification': verification,
      };

  factory SenseItemRecord.fromJson(Map<String, dynamic> json) =>
      SenseItemRecord(
        id: json['id'] as String,
        categoryId: json['categoryId'] as String,
        senseName: json['senseName'] as String,
        itemIdentified: json['itemIdentified'] as String,
        selectedActions:
            List<String>.from(json['selectedActions'] as List? ?? []),
        customAction: (json['customAction'] as String?) ?? '',
        observation: (json['observation'] as String?) ?? '',
        smartTip: (json['smartTip'] as String?) ?? '',
        decision: (json['decision'] as String?) ?? '',
        execution: (json['execution'] as String?) ?? '',
        deadlineDate: DateTime.parse(json['deadlineDate'] as String),
        verification: (json['verification'] as String?) ?? '',
      );
}

class AiAnalysisResult {
  final String diagnosis;
  final List<String> recordedProblems;
  final List<String> possibleCauses;
  final List<String> strengths;
  final List<String> recommendations;
  final String priorityOrder;
  final int nextAuditDays;
  final bool generatedByExternalAi;

  const AiAnalysisResult({
    required this.diagnosis,
    required this.recordedProblems,
    required this.possibleCauses,
    required this.strengths,
    required this.recommendations,
    required this.priorityOrder,
    required this.nextAuditDays,
    this.generatedByExternalAi = false,
  });

  Map<String, dynamic> toJson() => {
        'diagnosis': diagnosis,
        'recordedProblems': recordedProblems,
        'possibleCauses': possibleCauses,
        'strengths': strengths,
        'recommendations': recommendations,
        'priorityOrder': priorityOrder,
        'nextAuditDays': nextAuditDays,
        'generatedByExternalAi': generatedByExternalAi,
      };

  factory AiAnalysisResult.fromJson(Map<String, dynamic> json) =>
      AiAnalysisResult(
        diagnosis: json['diagnosis'] as String,
        recordedProblems:
            List<String>.from(json['recordedProblems'] as List? ?? []),
        possibleCauses:
            List<String>.from(json['possibleCauses'] as List? ?? []),
        strengths: List<String>.from(json['strengths'] as List? ?? []),
        recommendations:
            List<String>.from(json['recommendations'] as List? ?? []),
        priorityOrder: (json['priorityOrder'] as String?) ?? '',
        nextAuditDays: (json['nextAuditDays'] as int?) ?? 30,
        generatedByExternalAi:
            (json['generatedByExternalAi'] as bool?) ?? false,
      );
}

class AuditRecord {
  final String id;
  final String templateId;
  final String templateName;
  final String area;
  final String auditor;
  final AuditMode mode;
  final DateTime createdAt;
  final List<CategoryCriteria> categories;
  final List<QuestionScore> answers;
  final List<SenseItemRecord> itemRecords;
  final String generalObservation;
  final AiAnalysisResult? analysis;

  const AuditRecord({
    required this.id,
    required this.templateId,
    required this.templateName,
    required this.area,
    required this.auditor,
    required this.mode,
    required this.createdAt,
    required this.categories,
    required this.answers,
    this.itemRecords = const [],
    this.generalObservation = '',
    this.analysis,
  });

  double get overallPercent {
    if (answers.isEmpty) return 0;
    double weightedSum = 0;
    double maxWeighted = 0;
    for (final a in answers) {
      weightedSum += a.score * a.weight;
      maxWeighted += 5.0 * a.weight;
    }
    if (maxWeighted == 0) return 0;
    return (weightedSum / maxWeighted) * 100.0;
  }

  double categoryPercent(String categoryId) {
    final items = answers.where((a) => a.categoryId == categoryId).toList();
    if (items.isEmpty) return 0;
    double sum = 0;
    double max = 0;
    for (final a in items) {
      sum += a.score * a.weight;
      max += 5.0 * a.weight;
    }
    return max == 0 ? 0 : (sum / max) * 100.0;
  }

  int get compliantCount => answers.where((a) => a.score >= 4).length;
  int get attentionCount => answers.where((a) => a.score == 3).length;
  int get nonCompliantCount => answers.where((a) => a.score <= 2).length;

  String get statusLabel {
    final p = overallPercent;
    if (p >= 90) return 'Excelente!';
    if (p >= 75) return 'Bom';
    if (p >= 60) return 'Atenção';
    return 'Crítico';
  }

  String get statusDescription {
    final p = overallPercent;
    if (p >= 90) return 'Sua área está bem organizada.';
    if (p >= 75) return 'Bom nível geral, com pontos de melhoria.';
    if (p >= 60) return 'Exige correções prioritárias nos sensos menores.';
    return 'Necessita plano de ação imediato.';
  }

  AuditRecord copyWith({
    AiAnalysisResult? analysis,
    List<SenseItemRecord>? itemRecords,
  }) =>
      AuditRecord(
        id: id,
        templateId: templateId,
        templateName: templateName,
        area: area,
        auditor: auditor,
        mode: mode,
        createdAt: createdAt,
        categories: categories,
        answers: answers,
        itemRecords: itemRecords ?? this.itemRecords,
        generalObservation: generalObservation,
        analysis: analysis ?? this.analysis,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'templateName': templateName,
        'area': area,
        'auditor': auditor,
        'mode': mode.name,
        'createdAt': createdAt.toIso8601String(),
        'categories': categories.map((c) => c.toJson()).toList(),
        'answers': answers.map((a) => a.toJson()).toList(),
        'itemRecords': itemRecords.map((r) => r.toJson()).toList(),
        'generalObservation': generalObservation,
        'analysis': analysis?.toJson(),
      };

  factory AuditRecord.fromJson(Map<String, dynamic> json) => AuditRecord(
        id: json['id'] as String,
        templateId: json['templateId'] as String,
        templateName: json['templateName'] as String,
        area: json['area'] as String,
        auditor: (json['auditor'] as String?) ?? 'Auditor',
        mode: AuditMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => AuditMode.profissional,
        ),
        createdAt: DateTime.parse(json['createdAt'] as String),
        categories: (json['categories'] as List<dynamic>)
            .map((e) => CategoryCriteria.fromJson(e as Map<String, dynamic>))
            .toList(),
        answers: (json['answers'] as List<dynamic>)
            .map((e) => QuestionScore.fromJson(e as Map<String, dynamic>))
            .toList(),
        itemRecords: (json['itemRecords'] as List<dynamic>?)
                ?.map((e) =>
                    SenseItemRecord.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        generalObservation: (json['generalObservation'] as String?) ?? '',
        analysis: json['analysis'] != null
            ? AiAnalysisResult.fromJson(
                json['analysis'] as Map<String, dynamic>)
            : null,
      );
}

enum TaskStatus { pendente, emAndamento, concluida }

class ActionTask {
  final String id;
  final String auditId;
  final String area;
  final String title;
  final String priority;
  final String responsible;
  final DateTime dueDate;
  final TaskStatus status;
  final String? beforePhotoPath;
  final String? afterPhotoPath;

  const ActionTask({
    required this.id,
    required this.auditId,
    required this.area,
    required this.title,
    required this.priority,
    required this.responsible,
    required this.dueDate,
    this.status = TaskStatus.pendente,
    this.beforePhotoPath,
    this.afterPhotoPath,
  });

  bool get isOverdue =>
      status != TaskStatus.concluida &&
      DateTime.now().isAfter(dueDate);

  ActionTask copyWith({
    TaskStatus? status,
    String? responsible,
    DateTime? dueDate,
    String? beforePhotoPath,
    String? afterPhotoPath,
  }) =>
      ActionTask(
        id: id,
        auditId: auditId,
        area: area,
        title: title,
        priority: priority,
        responsible: responsible ?? this.responsible,
        dueDate: dueDate ?? this.dueDate,
        status: status ?? this.status,
        beforePhotoPath: beforePhotoPath ?? this.beforePhotoPath,
        afterPhotoPath: afterPhotoPath ?? this.afterPhotoPath,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'auditId': auditId,
        'area': area,
        'title': title,
        'priority': priority,
        'responsible': responsible,
        'dueDate': dueDate.toIso8601String(),
        'status': status.name,
        'beforePhotoPath': beforePhotoPath,
        'afterPhotoPath': afterPhotoPath,
      };

  factory ActionTask.fromJson(Map<String, dynamic> json) => ActionTask(
        id: json['id'] as String,
        auditId: json['auditId'] as String,
        area: json['area'] as String,
        title: json['title'] as String,
        priority: json['priority'] as String,
        responsible: json['responsible'] as String,
        dueDate: DateTime.parse(json['dueDate'] as String),
        status: TaskStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => TaskStatus.pendente,
        ),
        beforePhotoPath: json['beforePhotoPath'] as String?,
        afterPhotoPath: json['afterPhotoPath'] as String?,
      );
}

class AuditReminder {
  final String id;
  final String title;
  final String area;
  final DateTime scheduledDate;
  final bool completed;

  const AuditReminder({
    required this.id,
    required this.title,
    required this.area,
    required this.scheduledDate,
    this.completed = false,
  });

  AuditReminder copyWith({bool? completed}) => AuditReminder(
        id: id,
        title: title,
        area: area,
        scheduledDate: scheduledDate,
        completed: completed ?? this.completed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'area': area,
        'scheduledDate': scheduledDate.toIso8601String(),
        'completed': completed,
      };

  factory AuditReminder.fromJson(Map<String, dynamic> json) => AuditReminder(
        id: json['id'] as String,
        title: json['title'] as String,
        area: json['area'] as String,
        scheduledDate: DateTime.parse(json['scheduledDate'] as String),
        completed: (json['completed'] as bool?) ?? false,
      );
}

String formatDateBr(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final mon = d.month.toString().padLeft(2, '0');
  return '$day/$mon/${d.year}';
}

List<CategoryCriteria> defaultFiveSCategories({required bool isPersonal}) {
  return [
    CategoryCriteria(
      id: 'seiri',
      code: 'Seiri',
      name: 'Utilização',
      subtitle: 'Apenas o necessário?',
      colorValue: 0xFFE53935,
      questions: isPersonal
          ? const [
              AuditQuestion(
                  id: 's1_q1',
                  text: 'Itens sem uso nos últimos meses foram descartados/doados?'),
              AuditQuestion(
                  id: 's1_q2',
                  text: 'Superfícies (mesa, armário, celular) contêm apenas o essencial?'),
              AuditQuestion(
                  id: 's1_q3',
                  text: 'Arquivos digitais ou papéis duplicados/obsoletos foram eliminados?'),
            ]
          : const [
              AuditQuestion(
                  id: 's1_p1',
                  text: 'Materiais, ferramentas e equipamentos desnecessários foram removidos?'),
              AuditQuestion(
                  id: 's1_p2',
                  text: 'Corredores, bancadas e estoques estão livres de itens obsoletos?'),
              AuditQuestion(
                  id: 's1_p3',
                  text: 'Documentos e registros físicos/digitais sem uso foram arquivados ou descartados?'),
            ],
    ),
    CategoryCriteria(
      id: 'seiton',
      code: 'Seiton',
      name: 'Organização',
      subtitle: 'Tudo no seu lugar?',
      colorValue: 0xFFFBC02D,
      questions: isPersonal
          ? const [
              AuditQuestion(
                  id: 's2_q1',
                  text: 'Cada objeto pessoal tem um local fixo e fácil de acessar?'),
              AuditQuestion(
                  id: 's2_q2',
                  text: 'Gavetas, pastas de estudo/finanças e cabos estão organizados?'),
              AuditQuestion(
                  id: 's2_q3',
                  text: 'É possível encontrar qualquer item importante em menos de 30 segundos?'),
            ]
          : const [
              AuditQuestion(
                  id: 's2_p1',
                  text: 'Cada ferramenta, estoque e documento possui local definido e identificado?'),
              AuditQuestion(
                  id: 's2_p2',
                  text: 'Etiquetas, demarcações de piso e quadros de gestão visual estão legíveis?'),
              AuditQuestion(
                  id: 's2_p3',
                  text: 'Itens de uso frequente ficam próximos ao posto de trabalho?'),
            ],
    ),
    CategoryCriteria(
      id: 'seiso',
      code: 'Seiso',
      name: 'Limpeza',
      subtitle: 'Limpo e conservado?',
      colorValue: 0xFF00C49A,
      questions: isPersonal
          ? const [
              AuditQuestion(
                  id: 's3_q1',
                  text: 'O ambiente (quarto, mesa, casa) está livre de poeira, lixo e sujeira?'),
              AuditQuestion(
                  id: 's3_q2',
                  text: 'Equipamentos (notebook, eletrônicos, utensílios) estão limpos e conservados?'),
              AuditQuestion(
                  id: 's3_q3',
                  text: 'As fontes de bagunça ou sujeira recorrente foram identificadas?'),
            ]
          : const [
              AuditQuestion(
                  id: 's3_p1',
                  text: 'Pisos, bancadas, máquinas e escritórios estão limpos e sem vazamentos/resíduos?'),
              AuditQuestion(
                  id: 's3_p2',
                  text: 'Lixeiras e coletores seletivos estão adequados e não transbordando?'),
              AuditQuestion(
                  id: 's3_p3',
                  text: 'A limpeza faz parte da rotina de inspeção dos equipamentos?'),
            ],
    ),
    CategoryCriteria(
      id: 'seiketsu',
      code: 'Seiketsu',
      name: 'Padronização',
      subtitle: 'Segue os padrões?',
      colorValue: 0xFF1D84F2,
      questions: isPersonal
          ? const [
              AuditQuestion(
                  id: 's4_q1',
                  text: 'Existem regras claras de organização (ex.: caixa de entrada, pastas financeiras)?'),
              AuditQuestion(
                  id: 's4_q2',
                  text: 'Os ambientes seguem um padrão visual uniforme e funcional?'),
              AuditQuestion(
                  id: 's4_q3',
                  text: 'Há checklists ou horários fixos para revisar estudos, finanças e tarefas?'),
            ]
          : const [
              AuditQuestion(
                  id: 's4_p1',
                  text: 'Existem procedimentos padrão (POPs) visíveis e atualizados no setor?'),
              AuditQuestion(
                  id: 's4_p2',
                  text: 'Cores, etiquetas, sinalização de segurança e padrões de estoque estão uniformes?'),
              AuditQuestion(
                  id: 's4_p3',
                  text: 'Qualquer colaborador novo entende facilmente onde tudo deve ficar?'),
            ],
    ),
    CategoryCriteria(
      id: 'shitsuke',
      code: 'Shitsuke',
      name: 'Disciplina',
      subtitle: 'Mantém a rotina?',
      colorValue: 0xFF8E24AA,
      questions: isPersonal
          ? const [
              AuditQuestion(
                  id: 's5_q1',
                  text: 'Os itens são devolvidos ao lugar logo após o uso diariamente?'),
              AuditQuestion(
                  id: 's5_q2',
                  text: 'A rotina semanal de revisão/organização está sendo cumprida?'),
              AuditQuestion(
                  id: 's5_q3',
                  text: 'Os combinados da casa ou plano de estudos são mantidos sem cobrança?'),
            ]
          : const [
              AuditQuestion(
                  id: 's5_p1',
                  text: 'A equipe mantém os padrões 5S no dia a dia sem depender de auditoria?'),
              AuditQuestion(
                  id: 's5_p2',
                  text: 'Auditorias anteriores tiveram planos de ação concluídos no prazo?'),
              AuditQuestion(
                  id: 's5_p3',
                  text: 'Os colaboradores utilizam EPIs e respeitam normas de segurança e qualidade?'),
            ],
    ),
  ];
}

List<AuditTemplate> defaultTemplates() => [
      AuditTemplate(
        id: 'tpl_pessoal_casa',
        name: '5S Pessoal (Casa, Estudos e Rotina)',
        areaDefault: 'Casa / Quarto / Estudos',
        mode: AuditMode.pessoal,
        categories: defaultFiveSCategories(isPersonal: true),
      ),
      AuditTemplate(
        id: 'tpl_pessoal_digital',
        name: '5S Digital e Financeiro',
        areaDefault: 'Computador / Celular / Finanças',
        mode: AuditMode.pessoal,
        categories: defaultFiveSCategories(isPersonal: true),
      ),
      AuditTemplate(
        id: 'tpl_prof_empresa',
        name: '5S Empresarial (Produção / Escritório)',
        areaDefault: 'Produção / Escritório',
        mode: AuditMode.profissional,
        categories: defaultFiveSCategories(isPersonal: false),
      ),
      AuditTemplate(
        id: 'tpl_prof_estoque',
        name: '5S Estoque e Almoxarifado',
        areaDefault: 'Almoxarifado / Estoque',
        mode: AuditMode.profissional,
        categories: defaultFiveSCategories(isPersonal: false),
      ),
      AuditTemplate(
        id: 'tpl_pdca_custom',
        name: 'Modelo PDCA / Melhoria Contínua',
        areaDefault: 'Projeto / Processo',
        mode: AuditMode.personalizado,
        framework: 'PDCA',
        categories: const [
          CategoryCriteria(
            id: 'plan',
            code: 'Plan',
            name: 'Planejar',
            subtitle: 'Metas e plano definidos?',
            colorValue: 0xFF1D84F2,
            questions: [
              AuditQuestion(
                  id: 'pdca_p1',
                  text: 'O problema e a meta estão claramente definidos com dados?'),
              AuditQuestion(
                  id: 'pdca_p2',
                  text: 'As causas raízes foram investigadas (ex.: 5 Porquês)?'),
            ],
          ),
          CategoryCriteria(
            id: 'do',
            code: 'Do',
            name: 'Executar',
            subtitle: 'Ações aplicadas?',
            colorValue: 0xFF1DB954,
            questions: [
              AuditQuestion(
                  id: 'pdca_d1',
                  text: 'O plano de ação foi executado conforme prazos e responsáveis?'),
            ],
          ),
          CategoryCriteria(
            id: 'check',
            code: 'Check',
            name: 'Verificar',
            subtitle: 'Resultados medidos?',
            colorValue: 0xFFFBC02D,
            questions: [
              AuditQuestion(
                  id: 'pdca_c1',
                  text: 'Os indicadores pós-ação confirmam melhoria real?'),
            ],
          ),
          CategoryCriteria(
            id: 'act',
            code: 'Act',
            name: 'Agir / Padronizar',
            subtitle: 'Aprendizado mantido?',
            colorValue: 0xFF8E24AA,
            questions: [
              AuditQuestion(
                  id: 'pdca_a1',
                  text: 'Os ganhos foram padronizados ou corrigidos em novo ciclo?'),
            ],
          ),
        ],
      ),
    ];
