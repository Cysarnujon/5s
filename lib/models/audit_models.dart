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

enum AnswerCompliance { conforme, parcial, naoConforme, naoAplicavel }

extension AnswerComplianceExt on AnswerCompliance {
  String get label {
    switch (this) {
      case AnswerCompliance.conforme:
        return 'Conforme';
      case AnswerCompliance.parcial:
        return 'Parcial';
      case AnswerCompliance.naoConforme:
        return 'Não conforme';
      case AnswerCompliance.naoAplicavel:
        return 'Não aplicável';
    }
  }

  Color get color {
    switch (this) {
      case AnswerCompliance.conforme:
        return const Color(0xFF1DB954);
      case AnswerCompliance.parcial:
        return const Color(0xFFFBC02D);
      case AnswerCompliance.naoConforme:
        return const Color(0xFFE53935);
      case AnswerCompliance.naoAplicavel:
        return const Color(0xFF64748B);
    }
  }

  int get numericScore {
    switch (this) {
      case AnswerCompliance.conforme:
        return 5;
      case AnswerCompliance.parcial:
        return 3;
      case AnswerCompliance.naoConforme:
        return 0;
      case AnswerCompliance.naoAplicavel:
        return 0;
    }
  }

  bool get isApplicable => this != AnswerCompliance.naoAplicavel;
  bool get needsAction =>
      this == AnswerCompliance.parcial ||
      this == AnswerCompliance.naoConforme;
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

enum TaskStatus { pendente, emAndamento, concluida }

extension TaskStatusExt on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.pendente:
        return 'Pendente';
      case TaskStatus.emAndamento:
        return 'Em andamento';
      case TaskStatus.concluida:
        return 'Concluído';
    }
  }
}

class QuestionTopic {
  final String id;
  final String title;
  final List<String> actions;
  final String categoryId;

  const QuestionTopic({
    required this.id,
    required this.title,
    this.actions = const [],
    this.categoryId = '',
  });

  QuestionTopic copyWith({
    String? title,
    List<String>? actions,
    String? categoryId,
  }) =>
      QuestionTopic(
        id: id,
        title: title ?? this.title,
        actions: actions ?? this.actions,
        categoryId: categoryId ?? this.categoryId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'actions': actions,
        'categoryId': categoryId,
      };

  factory QuestionTopic.fromJson(Map<String, dynamic> json) => QuestionTopic(
        id: json['id'] as String,
        title: json['title'] as String,
        actions: List<String>.from(json['actions'] as List? ?? []),
        categoryId: (json['categoryId'] as String?) ?? '',
      );
}

class QuestionScore {
  final String questionId;
  final String categoryId;
  final String questionText;
  final AnswerCompliance compliance;
  final double weight;
  final String observation;
  final String problemDescription;
  final String chosenAction;
  final List<QuestionTopic> topics;
  final String responsible;
  final DateTime? dueDate;
  final TaskStatus actionStatus;
  final bool hasRecordedProblem;
  final String? photoPath;

  const QuestionScore({
    required this.questionId,
    required this.categoryId,
    required this.questionText,
    this.compliance = AnswerCompliance.conforme,
    this.weight = 1.0,
    this.observation = '',
    this.problemDescription = '',
    this.chosenAction = '',
    this.topics = const [],
    this.responsible = '',
    this.dueDate,
    this.actionStatus = TaskStatus.pendente,
    this.hasRecordedProblem = false,
    this.photoPath,
  });

  int get score => compliance.numericScore;

  QuestionScore copyWith({
    AnswerCompliance? compliance,
    String? observation,
    String? problemDescription,
    String? chosenAction,
    List<QuestionTopic>? topics,
    String? responsible,
    DateTime? dueDate,
    TaskStatus? actionStatus,
    bool? hasRecordedProblem,
    String? photoPath,
  }) {
    return QuestionScore(
      questionId: questionId,
      categoryId: categoryId,
      questionText: questionText,
      compliance: compliance ?? this.compliance,
      weight: weight,
      observation: observation ?? this.observation,
      problemDescription: problemDescription ?? this.problemDescription,
      chosenAction: chosenAction ?? this.chosenAction,
      topics: topics ?? this.topics,
      responsible: responsible ?? this.responsible,
      dueDate: dueDate ?? this.dueDate,
      actionStatus: actionStatus ?? this.actionStatus,
      hasRecordedProblem: hasRecordedProblem ?? this.hasRecordedProblem,
      photoPath: photoPath ?? this.photoPath,
    );
  }

  Map<String, dynamic> toJson() => {
        'questionId': questionId,
        'categoryId': categoryId,
        'questionText': questionText,
        'compliance': compliance.name,
        'score': score,
        'weight': weight,
        'observation': observation,
        'problemDescription': problemDescription,
        'chosenAction': chosenAction,
        'topics': topics.map((t) => t.toJson()).toList(),
        'responsible': responsible,
        'dueDate': dueDate?.toIso8601String(),
        'actionStatus': actionStatus.name,
        'hasRecordedProblem': hasRecordedProblem,
        'photoPath': photoPath,
      };

  factory QuestionScore.fromJson(Map<String, dynamic> json) {
    AnswerCompliance parsedCompliance;
    if (json['compliance'] != null) {
      parsedCompliance = AnswerCompliance.values.firstWhere(
        (c) => c.name == json['compliance'],
        orElse: () => AnswerCompliance.conforme,
      );
    } else {
      final oldScore = (json['score'] as int?) ?? 5;
      if (oldScore >= 4) {
        parsedCompliance = AnswerCompliance.conforme;
      } else if (oldScore == 3) {
        parsedCompliance = AnswerCompliance.parcial;
      } else {
        parsedCompliance = AnswerCompliance.naoConforme;
      }
    }

    return QuestionScore(
      questionId: json['questionId'] as String,
      categoryId: json['categoryId'] as String,
      questionText: json['questionText'] as String,
      compliance: parsedCompliance,
      weight: (json['weight'] as num?)?.toDouble() ?? 1.0,
      observation: (json['observation'] as String?) ?? '',
      problemDescription: (json['problemDescription'] as String?) ?? '',
      chosenAction: (json['chosenAction'] as String?) ?? '',
      topics: (json['topics'] as List<dynamic>?)
              ?.map((e) => QuestionTopic.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      responsible: (json['responsible'] as String?) ?? '',
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'] as String)
          : null,
      actionStatus: TaskStatus.values.firstWhere(
        (s) => s.name == json['actionStatus'],
        orElse: () => TaskStatus.pendente,
      ),
      hasRecordedProblem: (json['hasRecordedProblem'] as bool?) ?? false,
      photoPath: json['photoPath'] as String?,
    );
  }
}

class SenseItemRecord {
  final String id;
  final String categoryId;
  final String senseName;
  final String itemIdentified;
  final Map<String, String> extraFields;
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
    this.extraFields = const {},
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
    final actionsText = allChosenActions.isEmpty
        ? 'Nenhuma selecionada'
        : allChosenActions.join(', ');
    final extras = extraFields.entries
        .where((e) => e.value.trim().isNotEmpty)
        .map((e) => '${e.key.toUpperCase()}: ${e.value.trim()}')
        .join('\n');
    return '''
SENSO: $senseName
IDENTIFICAÇÃO: $itemIdentified
${extras.isEmpty ? '' : '$extras\n'}AÇÕES ESCOLHIDAS: $actionsText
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
        'extraFields': extraFields,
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
        extraFields: Map<String, String>.from(
            json['extraFields'] as Map? ?? const {}),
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
  final List<QuestionTopic> senseTopics;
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
    this.senseTopics = const [],
    this.itemRecords = const [],
    this.generalObservation = '',
    this.analysis,
  });

  double get overallPercent {
    final applicable =
        answers.where((a) => a.compliance.isApplicable).toList();
    if (applicable.isEmpty) return 0;
    double weightedSum = 0;
    double maxWeighted = 0;
    for (final a in applicable) {
      weightedSum += a.score * a.weight;
      maxWeighted += 5.0 * a.weight;
    }
    if (maxWeighted == 0) return 0;
    return (weightedSum / maxWeighted) * 100.0;
  }

  double categoryPercent(String categoryId) {
    final items = answers
        .where((a) => a.categoryId == categoryId && a.compliance.isApplicable)
        .toList();
    if (items.isEmpty) return 0;
    double sum = 0;
    double max = 0;
    for (final a in items) {
      sum += a.score * a.weight;
      max += 5.0 * a.weight;
    }
    return max == 0 ? 0 : (sum / max) * 100.0;
  }

  int get compliantCount =>
      answers.where((a) => a.compliance == AnswerCompliance.conforme).length;
  int get attentionCount =>
      answers.where((a) => a.compliance == AnswerCompliance.parcial).length;
  int get nonCompliantCount => answers
      .where((a) => a.compliance == AnswerCompliance.naoConforme)
      .length;
  int get notApplicableCount => answers
      .where((a) => a.compliance == AnswerCompliance.naoAplicavel)
      .length;
  int get totalApplicableCount =>
      answers.where((a) => a.compliance.isApplicable).length;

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
    List<QuestionTopic>? senseTopics,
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
        senseTopics: senseTopics ?? this.senseTopics,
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
        'senseTopics': senseTopics.map((t) => t.toJson()).toList(),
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
        senseTopics: (json['senseTopics'] as List<dynamic>?)
                ?.map((e) => QuestionTopic.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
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
      status != TaskStatus.concluida && DateTime.now().isAfter(dueDate);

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
  return const [
    CategoryCriteria(
      id: 'seiri',
      code: 'Seiri',
      name: 'Utilização',
      subtitle: 'O que é necessário e desnecessário?',
      colorValue: 0xFFE53935,
      questions: [
        AuditQuestion(id: 's1_1', text: 'Existem objetos que você não utiliza mais?'),
        AuditQuestion(id: 's1_2', text: 'Existem roupas que não usa há muito tempo?'),
        AuditQuestion(id: 's1_3', text: 'Existem materiais duplicados ou em excesso?'),
        AuditQuestion(id: 's1_4', text: 'Existem ferramentas sem utilidade?'),
        AuditQuestion(id: 's1_5', text: 'Existem documentos antigos que não precisam ser mantidos?'),
        AuditQuestion(id: 's1_6', text: 'Existem produtos vencidos?'),
        AuditQuestion(id: 's1_7', text: 'Existem equipamentos quebrados ou sem funcionamento?'),
        AuditQuestion(id: 's1_8', text: 'Existem arquivos digitais desnecessários?'),
        AuditQuestion(id: 's1_9', text: 'Existem materiais guardados sem finalidade definida?'),
        AuditQuestion(id: 's1_10', text: 'A quantidade de objetos corresponde à sua necessidade?'),
        AuditQuestion(id: 's1_11', text: 'Existem materiais que poderiam ser compartilhados?'),
        AuditQuestion(id: 's1_12', text: 'Existem itens que poderiam ser vendidos ou doados?'),
        AuditQuestion(id: 's1_13', text: 'Existem objetos que precisam de reparo antes de serem reutilizados?'),
        AuditQuestion(id: 's1_14', text: 'Existem materiais que deveriam ser descartados corretamente?'),
        AuditQuestion(id: 's1_15', text: 'Tudo o que está no ambiente possui uma finalidade?'),
      ],
    ),
    CategoryCriteria(
      id: 'seiton',
      code: 'Seiton',
      name: 'Organização',
      subtitle: 'Cada coisa está no seu lugar?',
      colorValue: 0xFFFBC02D,
      questions: [
        AuditQuestion(id: 's2_1', text: 'Todos os objetos possuem um local definido?'),
        AuditQuestion(id: 's2_2', text: 'Os objetos estão guardados nos lugares corretos?'),
        AuditQuestion(id: 's2_3', text: 'Os itens mais utilizados estão em locais de fácil acesso?'),
        AuditQuestion(id: 's2_4', text: 'Existe identificação nos armários, caixas e gavetas?'),
        AuditQuestion(id: 's2_5', text: 'Os materiais estão separados por categorias?'),
        AuditQuestion(id: 's2_6', text: 'Existe excesso de objetos nos espaços de armazenamento?'),
        AuditQuestion(id: 's2_7', text: 'Os documentos estão organizados?'),
        AuditQuestion(id: 's2_8', text: 'As ferramentas estão organizadas e identificadas?'),
        AuditQuestion(id: 's2_9', text: 'Os produtos estão armazenados corretamente?'),
        AuditQuestion(id: 's2_10', text: 'Existe uma identificação visual dos espaços?'),
        AuditQuestion(id: 's2_11', text: 'É fácil encontrar qualquer objeto quando necessário?'),
        AuditQuestion(id: 's2_12', text: 'Os corredores e passagens estão livres?'),
        AuditQuestion(id: 's2_13', text: 'Existe um padrão para guardar os objetos?'),
        AuditQuestion(id: 's2_14', text: 'Os espaços são aproveitados adequadamente?'),
        AuditQuestion(id: 's2_15', text: 'Os objetos são devolvidos aos seus lugares depois do uso?'),
      ],
    ),
    CategoryCriteria(
      id: 'seiso',
      code: 'Seiso',
      name: 'Limpeza',
      subtitle: 'Limpo e conservado?',
      colorValue: 0xFF00C49A,
      questions: [
        AuditQuestion(id: 's3_1', text: 'O ambiente está limpo?'),
        AuditQuestion(id: 's3_2', text: 'Os pisos estão limpos e conservados?'),
        AuditQuestion(id: 's3_3', text: 'As paredes estão livres de sujeiras?'),
        AuditQuestion(id: 's3_4', text: 'Os móveis estão limpos?'),
        AuditQuestion(id: 's3_5', text: 'Os equipamentos estão limpos?'),
        AuditQuestion(id: 's3_6', text: 'Os objetos estão livres de poeira?'),
        AuditQuestion(id: 's3_7', text: 'Existem locais com acúmulo de sujeira?'),
        AuditQuestion(id: 's3_8', text: 'Existem lixeiras adequadas?'),
        AuditQuestion(id: 's3_9', text: 'O lixo é retirado regularmente?'),
        AuditQuestion(id: 's3_10', text: 'Existem manchas, vazamentos ou infiltrações?'),
        AuditQuestion(id: 's3_11', text: 'Os materiais de limpeza estão organizados?'),
        AuditQuestion(id: 's3_12', text: 'Os banheiros estão limpos e higienizados?'),
        AuditQuestion(id: 's3_13', text: 'Os alimentos e produtos estão armazenados em condições adequadas?'),
        AuditQuestion(id: 's3_14', text: 'Existe uma rotina de limpeza?'),
        AuditQuestion(id: 's3_15', text: 'As fontes de sujeira são identificadas e eliminadas?'),
        AuditQuestion(id: 's3_16', text: 'Existe manutenção preventiva dos equipamentos?'),
        AuditQuestion(id: 's3_17', text: 'Todos sabem como realizar a limpeza corretamente?'),
      ],
    ),
    CategoryCriteria(
      id: 'seiketsu',
      code: 'Seiketsu',
      name: 'Padronização',
      subtitle: 'Existem padrões definidos?',
      colorValue: 0xFF1D84F2,
      questions: [
        AuditQuestion(id: 's4_1', text: 'Existem padrões de organização definidos?'),
        AuditQuestion(id: 's4_2', text: 'Existem padrões de limpeza?'),
        AuditQuestion(id: 's4_3', text: 'Existem instruções para guardar os materiais?'),
        AuditQuestion(id: 's4_4', text: 'Os objetos possuem identificação padronizada?'),
        AuditQuestion(id: 's4_5', text: 'Existem procedimentos documentados?'),
        AuditQuestion(id: 's4_6', text: 'As regras são conhecidas por todos?'),
        AuditQuestion(id: 's4_7', text: 'Existem checklists de verificação?'),
        AuditQuestion(id: 's4_8', text: 'Existe uma frequência definida para as atividades?'),
        AuditQuestion(id: 's4_9', text: 'Existem responsáveis pelas atividades?'),
        AuditQuestion(id: 's4_10', text: 'Existem fotografias demonstrando o padrão correto?'),
        AuditQuestion(id: 's4_11', text: 'Os ambientes seguem um mesmo padrão de organização?'),
        AuditQuestion(id: 's4_12', text: 'Existem indicadores para acompanhar os resultados?'),
        AuditQuestion(id: 's4_13', text: 'Os padrões são atualizados quando necessário?'),
        AuditQuestion(id: 's4_14', text: 'Existem instruções visuais nos locais de trabalho?'),
        AuditQuestion(id: 's4_15', text: 'Os procedimentos são seguidos corretamente?'),
        AuditQuestion(id: 's4_16', text: 'Existe um padrão para armazenar documentos e arquivos?'),
        AuditQuestion(id: 's4_17', text: 'As melhorias realizadas são registradas?'),
      ],
    ),
    CategoryCriteria(
      id: 'shitsuke',
      code: 'Shitsuke',
      name: 'Disciplina',
      subtitle: 'Os padrões são mantidos?',
      colorValue: 0xFF8E24AA,
      questions: [
        AuditQuestion(id: 's5_1', text: 'Os padrões estabelecidos são cumpridos?'),
        AuditQuestion(id: 's5_2', text: 'Os objetos são devolvidos aos seus lugares?'),
        AuditQuestion(id: 's5_3', text: 'A limpeza é realizada regularmente?'),
        AuditQuestion(id: 's5_4', text: 'As rotinas são mantidas?'),
        AuditQuestion(id: 's5_5', text: 'As pessoas seguem os procedimentos?'),
        AuditQuestion(id: 's5_6', text: 'Existem atrasos frequentes nas atividades?'),
        AuditQuestion(id: 's5_7', text: 'As auditorias são realizadas periodicamente?'),
        AuditQuestion(id: 's5_8', text: 'Os problemas encontrados são corrigidos?'),
        AuditQuestion(id: 's5_9', text: 'Existe acompanhamento dos planos de ação?'),
        AuditQuestion(id: 's5_10', text: 'Os responsáveis cumprem suas tarefas?'),
        AuditQuestion(id: 's5_11', text: 'Existem treinamentos periódicos?'),
        AuditQuestion(id: 's5_12', text: 'As pessoas participam das melhorias?'),
        AuditQuestion(id: 's5_13', text: 'Os resultados das auditorias são divulgados?'),
        AuditQuestion(id: 's5_14', text: 'As boas práticas são reconhecidas?'),
        AuditQuestion(id: 's5_15', text: 'Os problemas que já foram corrigidos voltam a acontecer?'),
        AuditQuestion(id: 's5_16', text: 'Existem metas de melhoria?'),
        AuditQuestion(id: 's5_17', text: 'Os resultados anteriores são comparados?'),
        AuditQuestion(id: 's5_18', text: 'Existe comprometimento com a melhoria contínua?'),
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
