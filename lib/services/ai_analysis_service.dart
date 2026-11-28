import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/audit_models.dart';

class AiAnalysisService {
  static Future<AiAnalysisResult> analyzeAudit(
    AuditRecord audit, {
    String apiKey = '',
    String provider = 'openai',
  }) async {
    if (apiKey.trim().isNotEmpty) {
      try {
        final remote = await _callExternalAi(audit, apiKey.trim(), provider);
        if (remote != null) return remote;
      } catch (_) {
        // Fallback automático para o motor local offline sem travar o app
      }
    }
    return _runDeterministicOfflineAnalysis(audit);
  }

  static AiAnalysisResult _runDeterministicOfflineAnalysis(AuditRecord audit) {
    final catStats = audit.categories.map((cat) {
      return MapEntry(cat, audit.categoryPercent(cat.id));
    }).toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    final lowest = catStats.first;
    final secondLowest = catStats.length > 1 ? catStats[1] : catStats.first;

    // 1. Problemas REALMENTE registrados nos dados
    final recordedProblems = <String>[];
    for (final t in audit.senseTopics) {
      final act =
          t.actions.isEmpty ? 'sem ação escolhida' : t.actions.join(', ');
      recordedProblems.add(
          '[Senso ${t.categoryId.toUpperCase()}] Tópico: "${t.title}" → Ações: $act');
    }

    for (final ans in audit.answers) {
      if (!ans.compliance.isApplicable) continue;
      if (ans.compliance.needsAction ||
          ans.hasRecordedProblem ||
          ans.problemDescription.trim().isNotEmpty ||
          ans.topics.isNotEmpty) {
        if (ans.topics.isNotEmpty) {
          for (final t in ans.topics) {
            final act = t.actions.isEmpty
                ? 'sem ação escolhida'
                : t.actions.join(', ');
            recordedProblems.add(
                '[${ans.compliance.label}] Tópico: "${t.title}" → Ações: $act (em "${ans.questionText}")');
          }
        } else {
          final prob = ans.problemDescription.trim().isNotEmpty
              ? ' | Problema: "${ans.problemDescription.trim()}"'
              : '';
          final act = ans.chosenAction.trim().isNotEmpty
              ? ' | Ação: ${ans.chosenAction.trim()}'
              : '';
          final obs = ans.observation.trim().isNotEmpty
              ? ' | Obs: "${ans.observation.trim()}"'
              : '';
          recordedProblems.add(
              '[${ans.compliance.label}] "${ans.questionText}"$prob$act$obs');
        }
      }
    }

    for (final item in audit.itemRecords) {
      final actions = item.allChosenActions.isEmpty
          ? 'sem ação selecionada'
          : item.allChosenActions.join(', ');
      recordedProblems.add(
          '[${item.senseName}] Item registrado: "${item.itemIdentified}" → Ações: $actions');
    }

    if (audit.generalObservation.trim().isNotEmpty) {
      recordedProblems.add(
          'Observação geral registrada: "${audit.generalObservation.trim()}"');
    }

    // 2. Pontos fortes reais (>= 85%)
    final strengths = <String>[
      'Conformidade geral de ${audit.overallPercent.toStringAsFixed(0)}% (${audit.compliantCount} de ${audit.totalApplicableCount} itens conformes).',
    ];
    for (final entry in catStats.where((e) => e.value >= 85)) {
      strengths.add(
          '${entry.key.name} (${entry.key.code}) bem mantida: ${entry.value.toStringAsFixed(0)}%.');
    }

    // 3. Hipóteses de causas possíveis (claramente marcadas como hipóteses)
    final possibleCauses = <String>[];
    final recommendations = <String>[];

    for (final entry in catStats.where((e) => e.value < 85)) {
      switch (entry.key.id) {
        case 'seiri':
          possibleCauses.add(
              '[Hipótese - Utilização] Acúmulo de itens sem critério de descarte ou falta de revisão periódica.');
          recommendations.add(
              'Aplicar triagem para separar itens necessários de obsoletos (doar, vender, reciclar ou descartar).');
          break;
        case 'seiton':
          possibleCauses.add(
              '[Hipótese - Organização] Falta de endereçamento visual fixo ou layout inadequado à frequência de uso.');
          recommendations.add(
              'Identificar locais e materiais com etiquetas e organizar por frequência de uso.');
          break;
        case 'seiso':
          possibleCauses.add(
              '[Hipótese - Limpeza] Rotina de limpeza reativa ou fontes de sujeira ainda não bloqueadas.');
          recommendations.add(
              'Definir checklist rápido diário de limpeza e eliminar focos de sujeira.');
          break;
        case 'seiketsu':
          possibleCauses.add(
              '[Hipótese - Padronização] Ausência de procedimentos visuais documentados ou critérios claros de verificação.');
          recommendations.add(
              'Criar padrões visuais (fotos de referência/POP) e reforçar rotina de verificação.');
          break;
        case 'shitsuke':
          possibleCauses.add(
              '[Hipótese - Disciplina] Falta de acompanhamento contínuo dos combinados e de auditorias recorrentes.');
          recommendations.add(
              'Estabelecer inspeções periódicas curtas e envolver os responsáveis no fechamento das ações.');
          break;
        default:
          possibleCauses.add(
              '[Hipótese - ${entry.key.name}] Desvio nos critérios avaliados abaixo de 85%.');
          recommendations.add(
              'Revisar os itens não conformes em ${entry.key.name} e definir responsável.');
      }
    }

    if (audit.itemRecords.isNotEmpty) {
      final countBySense = <String, int>{};
      for (final r in audit.itemRecords) {
        countBySense[r.senseName] = (countBySense[r.senseName] ?? 0) + 1;
      }
      final topSense = countBySense.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      if (topSense.first.value >= 2) {
        recommendations.insert(
          0,
          'Padrão detectado nos registros: ${topSense.first.value} situações concentradas em ${topSense.first.key}. Padronize uma rotina específica para eliminar a recorrência.',
        );
      } else {
        recommendations.insert(
          0,
          'Executar os ${audit.itemRecords.length} registro(s) de itens com foco nos prazos definidos na Etapa 2.',
        );
      }
    }

    if (recommendations.isEmpty) {
      recommendations.add(
          'Manter a rotina atual de auditorias e compartilhar boas práticas com outras áreas.');
    }

    final diagnosis = lowest.value < 85
        ? 'O principal ponto de atenção identificado nos dados é ${lowest.key.name} (${lowest.key.code}), com ${lowest.value.toStringAsFixed(0)}% de conformidade, seguido por ${secondLowest.key.name} (${secondLowest.value.toStringAsFixed(0)}%).'
        : 'A área "${audit.area}" atingiu ${audit.overallPercent.toStringAsFixed(0)}% de conformidade geral, com ${audit.senseTopics.length + audit.itemRecords.length} registro(s) mapeado(s).';

    final priorityOrder = lowest.value < 85
        ? 'Corrigir primeiro ${lowest.key.name} (${lowest.key.code}) e em seguida revisar ${secondLowest.key.name}.'
        : 'Executar os tópicos e registros planejados dentro do prazo e manter a disciplina atual.';

    final nextDays = audit.overallPercent < 65
        ? 15
        : (audit.overallPercent < 85 ? 30 : 45);

    return AiAnalysisResult(
      diagnosis: diagnosis,
      recordedProblems: recordedProblems,
      possibleCauses: possibleCauses,
      strengths: strengths,
      recommendations: recommendations,
      priorityOrder: priorityOrder,
      nextAuditDays: nextDays,
      generatedByExternalAi: false,
    );
  }

  static Future<AiAnalysisResult?> _callExternalAi(
    AuditRecord audit,
    String apiKey,
    String provider,
  ) async {
    final payload = {
      'area': audit.area,
      'mode': audit.mode.label,
      'overallPercent': audit.overallPercent.round(),
      'generalObservation': audit.generalObservation,
      'senseTopics': audit.senseTopics
          .map((t) => {
                'categoryId': t.categoryId,
                'title': t.title,
                'actions': t.actions,
              })
          .toList(),
      'categories': audit.categories
          .map((c) => {
                'name': '${c.code} - ${c.name}',
                'percent': audit.categoryPercent(c.id).round(),
              })
          .toList(),
      'answers': audit.answers
          .where((a) => a.compliance.isApplicable)
          .map((a) => {
                'question': a.questionText,
                'compliance': a.compliance.label,
                'topics': a.topics
                    .map((t) => {'title': t.title, 'actions': t.actions})
                    .toList(),
                'problemDescription': a.problemDescription,
                'chosenAction': a.chosenAction,
                'observation': a.observation,
              })
          .toList(),
      'itemRecords': audit.itemRecords
          .map((r) => {
                'sense': r.senseName,
                'itemIdentified': r.itemIdentified,
                'selectedActions': r.allChosenActions,
                'decision': r.decision,
                'execution': r.execution,
              })
          .toList(),
    };

    const systemInstruction =
        'Você é um especialista em Auditoria 5S e Qualidade. '
        'REGRA CRÍTICA: Separe estritamente "recordedProblems" (apenas problemas, desvios, tópicos e itens literalmente presentes no JSON) '
        'de "possibleCauses" (hipóteses plausíveis que NÃO foram confirmadas nos dados). Analise padrões entre os registros sem inventar fatos. '
        'Responda APENAS JSON válido com as chaves: '
        'diagnosis (string), recordedProblems (string[]), possibleCauses (string[]), '
        'strengths (string[]), recommendations (string[]), priorityOrder (string), nextAuditDays (int).';

    String? content;
    if (provider == 'gemini') {
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          '$systemInstruction\n\nDados da auditoria:\n${jsonEncode(payload)}'
                    }
                  ]
                }
              ],
              'generationConfig': {'responseMimeType': 'application/json'}
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        content = data['candidates']?[0]?['content']?['parts']?[0]?['text']
            as String?;
      }
    } else {
      final res = await http
          .post(
            Uri.parse('https://api.openai.com/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'model': 'gpt-4o-mini',
              'response_format': {'type': 'json_object'},
              'messages': [
                {'role': 'system', 'content': systemInstruction},
                {'role': 'user', 'content': jsonEncode(payload)},
              ],
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        content = data['choices']?[0]?['message']?['content'] as String?;
      }
    }

    if (content == null) return null;
    final parsed = jsonDecode(content) as Map<String, dynamic>;
    return AiAnalysisResult.fromJson({
      ...parsed,
      'generatedByExternalAi': true,
    });
  }

  static List<ActionTask> generateActionPlan(AuditRecord audit) {
    final analysis = audit.analysis ?? _runDeterministicOfflineAnalysis(audit);
    final tasks = <ActionTask>[];
    final now = DateTime.now();

    // 1. Tópicos gerais dos sensos
    for (var i = 0; i < audit.senseTopics.length; i++) {
      final t = audit.senseTopics[i];
      final act =
          t.actions.isNotEmpty ? ' → ${t.actions.join(", ")}' : '';
      tasks.add(
        ActionTask(
          id: '${audit.id}_st_$i',
          auditId: audit.id,
          area: audit.area,
          title: '[${t.categoryId.toUpperCase()}] ${t.title}$act',
          priority: 'Alta',
          responsible: audit.auditor,
          dueDate: now.add(const Duration(days: 5)),
        ),
      );
    }

    // 2. Tarefas geradas dos tópicos e perguntas com desvio
    for (var i = 0; i < audit.answers.length; i++) {
      final a = audit.answers[i];
      if (a.topics.isNotEmpty) {
        for (var j = 0; j < a.topics.length; j++) {
          final t = a.topics[j];
          final actText =
              t.actions.isNotEmpty ? ' → ${t.actions.join(", ")}' : '';
          tasks.add(
            ActionTask(
              id: '${audit.id}_q_${i}_t_$j',
              auditId: audit.id,
              area: audit.area,
              title: '[${a.compliance.label}] ${t.title}$actText',
              priority:
                  a.compliance == AnswerCompliance.naoConforme ? 'Alta' : 'Média',
              responsible: a.responsible.trim().isNotEmpty
                  ? a.responsible.trim()
                  : audit.auditor,
              dueDate: a.dueDate ?? now.add(const Duration(days: 5)),
              status: a.actionStatus,
            ),
          );
        }
      } else if (a.compliance.needsAction) {
        final desc = a.chosenAction.trim().isNotEmpty
            ? a.chosenAction.trim()
            : 'Corrigir item: ${a.questionText}';
        tasks.add(
          ActionTask(
            id: '${audit.id}_q_$i',
            auditId: audit.id,
            area: audit.area,
            title: '[${a.compliance.label}] $desc',
            priority:
                a.compliance == AnswerCompliance.naoConforme ? 'Alta' : 'Média',
            responsible: a.responsible.trim().isNotEmpty
                ? a.responsible.trim()
                : audit.auditor,
            dueDate: a.dueDate ?? now.add(const Duration(days: 5)),
            status: a.actionStatus,
          ),
        );
      }
    }

    // 3. Ações específicas dos registros por senso
    for (var i = 0; i < audit.itemRecords.length; i++) {
      final r = audit.itemRecords[i];
      final detail = r.execution.isNotEmpty ? ' (${r.execution})' : '';
      tasks.add(
        ActionTask(
          id: '${audit.id}_item_$i',
          auditId: audit.id,
          area: audit.area,
          title: '[${r.senseName}] ${r.itemIdentified}: ${r.decision}$detail',
          priority: 'Alta',
          responsible: audit.auditor,
          dueDate: r.deadlineDate,
        ),
      );
    }

    // 4. Recomendações gerais da IA
    int idx = 0;
    for (final rec in analysis.recommendations) {
      tasks.add(
        ActionTask(
          id: '${audit.id}_t_$idx',
          auditId: audit.id,
          area: audit.area,
          title: rec,
          priority: idx == 0 ? 'Alta' : 'Média',
          responsible: audit.auditor,
          dueDate: now.add(Duration(days: idx == 0 ? 3 : 7)),
        ),
      );
      idx++;
    }

    tasks.add(
      ActionTask(
        id: '${audit.id}_t_reavaliar',
        auditId: audit.id,
        area: audit.area,
        title: 'Realizar nova auditoria de acompanhamento (${audit.area})',
        priority: 'Média',
        responsible: audit.auditor,
        dueDate: now.add(Duration(days: analysis.nextAuditDays)),
      ),
    );
    return tasks;
  }

  static Future<String> askConsultant(
    String question, {
    AuditRecord? latestAudit,
    String apiKey = '',
    String provider = 'openai',
  }) async {
    final q = question.toLowerCase();
    if (apiKey.trim().isNotEmpty) {
      try {
        final contextText = latestAudit == null
            ? 'Sem auditoria recente.'
            : 'Última auditoria: área ${latestAudit.area}, conformidade ${latestAudit.overallPercent.round()}%.';
        if (provider == 'gemini') {
          final uri = Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey.trim()}');
          final res = await http
              .post(
                uri,
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'contents': [
                    {
                      'parts': [
                        {
                          'text':
                              'Você é um Consultor 5S prático em português. $contextText Pergunta: $question'
                        }
                      ]
                    }
                  ]
                }),
              )
              .timeout(const Duration(seconds: 15));
          if (res.statusCode == 200) {
            final d = jsonDecode(res.body);
            final t = d['candidates']?[0]?['content']?['parts']?[0]?['text'];
            if (t is String && t.isNotEmpty) return t;
          }
        } else {
          final res = await http
              .post(
                Uri.parse('https://api.openai.com/v1/chat/completions'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer ${apiKey.trim()}',
                },
                body: jsonEncode({
                  'model': 'gpt-4o-mini',
                  'messages': [
                    {
                      'role': 'system',
                      'content':
                          'Você é um Consultor 5S prático em português. $contextText'
                    },
                    {'role': 'user', 'content': question},
                  ],
                }),
              )
              .timeout(const Duration(seconds: 15));
          if (res.statusCode == 200) {
            final d = jsonDecode(res.body);
            final t = d['choices']?[0]?['message']?['content'];
            if (t is String && t.isNotEmpty) return t;
          }
        }
      } catch (_) {}
    }

    if (q.contains('seiri') || q.contains('utiliza')) {
      return 'Seiri (Utilização): Separe o que é necessário do desnecessário. Dica prática: use a regra dos 30 dias — se não usou recentemente e não tem uso crítico programado, descarte, doe ou remova do posto.';
    }
    if (q.contains('seiton') || q.contains('organiza')) {
      return 'Seiton (Organização): "Um lugar para cada coisa e cada coisa no seu lugar." Use etiquetas, demarcações visuais e deixe mais perto o que você usa todos os dias.';
    }
    if (q.contains('seiso') || q.contains('limp')) {
      return 'Seiso (Limpeza): Limpar também é inspecionar! Além de remover sujeira, identifique de onde ela vem para eliminar a causa raiz.';
    }
    if (q.contains('seiketsu') || q.contains('padron')) {
      return 'Seiketsu (Padronização): Transforme o que deu certo nos 3 primeiros sensos em regra visual simples (fotos de referência, cores e checklists curtos).';
    }
    if (q.contains('shitsuke') || q.contains('disciplin')) {
      return 'Shitsuke (Disciplina): Crie hábitos sustentáveis com auditorias rápidas (10 min por semana) e acompanhe o fechamento dos planos de ação.';
    }
    if (latestAudit != null &&
        (q.contains('melhor') ||
            q.contains('nota') ||
            q.contains('prioridade'))) {
      final analysis =
          latestAudit.analysis ?? _runDeterministicOfflineAnalysis(latestAudit);
      return 'Com base na sua auditoria "${latestAudit.area}" (${latestAudit.overallPercent.toStringAsFixed(0)}%):\n\n'
          '• Diagnóstico: ${analysis.diagnosis}\n'
          '• Prioridade: ${analysis.priorityOrder}\n'
          '• Próxima ação recomendada: ${analysis.recommendations.first}';
    }
    return 'Sou seu Consultor 5S! Pergunte sobre Seiri (Utilização), Seiton (Organização), Seiso (Limpeza), Seiketsu (Padronização), Shitsuke (Disciplina) ou peça orientação sobre sua última auditoria.';
  }
}
