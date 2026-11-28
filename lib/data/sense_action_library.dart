class SmartRecognition {
  final String categoryId;
  final String smartTip;
  final List<String> highlightedOptions;
  final String suggestedDecision;
  final String suggestedExecution;
  final String suggestedVerification;
  final String preventionTip;

  const SmartRecognition({
    required this.categoryId,
    required this.smartTip,
    required this.highlightedOptions,
    required this.suggestedDecision,
    required this.suggestedExecution,
    required this.suggestedVerification,
    required this.preventionTip,
  });
}

class SenseActionLibrary {
  static const Map<String, List<String>> optionsBySense = {
    'seiri': [
      'Doar',
      'Vender',
      'Trocar',
      'Reutilizar',
      'Reciclar',
      'Consertar',
      'Compartilhar',
      'Devolver',
      'Transferir para outro setor',
      'Guardar justificadamente',
      'Descartar corretamente',
    ],
    'seiton': [
      'Criar um local específico',
      'Separar por categorias',
      'Organizar por frequência de utilização',
      'Organizar por tamanho',
      'Organizar por cor',
      'Criar etiquetas',
      'Criar identificação visual',
      'Utilizar caixas organizadoras',
      'Utilizar divisórias',
      'Criar um mapa de localização',
      'Definir lugares fixos',
      'Reorganizar armários e gavetas',
      'Padronizar nomes de arquivos',
      'Eliminar obstáculos',
    ],
    'seiso': [
      'Limpar imediatamente',
      'Lavar',
      'Higienizar',
      'Remover manchas',
      'Remover poeira',
      'Eliminar resíduos',
      'Consertar vazamentos',
      'Eliminar fontes de sujeira',
      'Substituir materiais danificados',
      'Organizar produtos de limpeza',
      'Criar cronograma de limpeza',
      'Definir responsáveis',
      'Criar checklist de limpeza',
      'Fazer manutenção preventiva',
      'Contratar limpeza especializada',
    ],
    'seiketsu': [
      'Criar procedimentos',
      'Criar instruções de trabalho',
      'Criar padrões visuais',
      'Criar etiquetas padronizadas',
      'Criar checklists',
      'Criar cronogramas',
      'Definir responsáveis',
      'Criar regras de organização',
      'Padronizar armazenamento',
      'Padronizar identificação',
      'Criar fotografias de referência',
      'Criar indicadores',
      'Realizar treinamentos',
      'Revisar procedimentos',
      'Criar modelos de auditoria',
    ],
    'shitsuke': [
      'Criar hábitos diários',
      'Criar lembretes',
      'Criar rotinas semanais',
      'Estabelecer metas',
      'Definir responsáveis',
      'Criar calendário de auditorias',
      'Realizar treinamentos',
      'Fazer reuniões de acompanhamento',
      'Criar campanhas de conscientização',
      'Reconhecer boas práticas',
      'Acompanhar tarefas pendentes',
      'Criar indicadores de disciplina',
      'Investigar problemas recorrentes',
      'Criar ações preventivas',
      'Comparar resultados',
    ],
  };

  static List<String> optionsFor(String categoryId) {
    return optionsBySense[categoryId] ??
        const [
          'Corrigir imediatamente',
          'Definir responsável e prazo',
          'Criar padrão visual',
          'Monitorar em nova auditoria',
        ];
  }

  static String senseTitle(String categoryId) {
    switch (categoryId) {
      case 'seiri':
        return '1º S – Seiri: Utilização';
      case 'seiton':
        return '2º S – Seiton: Organização';
      case 'seiso':
        return '3º S – Seiso: Limpeza';
      case 'seiketsu':
        return '4º S – Seiketsu: Padronização';
      case 'shitsuke':
        return '5º S – Shitsuke: Disciplina';
      default:
        return 'Critério Personalizado';
    }
  }

  static String senseObjective(String categoryId) {
    switch (categoryId) {
      case 'seiri':
        return 'Identificar o que é necessário, desnecessário, útil ou está ocupando espaço sem necessidade.';
      case 'seiton':
        return 'Identificar se cada coisa possui um lugar adequado e se pode ser encontrada facilmente.';
      case 'seiso':
        return 'Identificar sujeiras, fontes de contaminação, problemas de conservação e oportunidades de prevenção.';
      case 'seiketsu':
        return 'Verificar se existem padrões definidos para manter a utilização, organização e limpeza.';
      case 'shitsuke':
        return 'Verificar se as pessoas mantêm os padrões e transformam as boas práticas em hábitos.';
      default:
        return 'Avaliar a conformidade dos critérios definidos.';
    }
  }

  static List<String> extraFieldLabels(String categoryId) {
    switch (categoryId) {
      case 'seiri':
        return ['Quantidade', 'Local', 'Problema encontrado'];
      case 'seiton':
        return ['Local', 'Problema encontrado'];
      case 'seiso':
        return ['Tipo de sujeira', 'Causa identificada'];
      case 'seiketsu':
        return ['Padrão inexistente ou inadequado', 'Padrão necessário'];
      case 'shitsuke':
        return ['Problema identificado', 'Frequência do problema', 'Responsável'];
      default:
        return ['Local', 'Problema encontrado'];
    }
  }

  static String itemFieldLabel(String categoryId) {
    switch (categoryId) {
      case 'seiri':
        return 'Item identificado';
      case 'seiton':
        return 'Item ou espaço identificado';
      case 'seiso':
        return 'Local ou objeto';
      case 'seiketsu':
        return 'Processo ou ambiente';
      case 'shitsuke':
        return 'Comportamento ou atividade';
      default:
        return 'Item ou situação identificada';
    }
  }

  static SmartRecognition recognizeSituation(
    String inputText, {
    String? forcedCategoryId,
  }) {
    final text = inputText.toLowerCase().trim();
    final cat = forcedCategoryId ?? detectSenseId(text);

    if (text.contains('camisa') ||
        text.contains('roupa') ||
        text.contains('blusa') ||
        text.contains('calça')) {
      if (cat == 'seiri') {
        return const SmartRecognition(
          categoryId: 'seiri',
          smartTip:
              'Antes de descartar, verifique se as peças estão em condições de doação, venda, troca ou reutilização.',
          highlightedOptions: [
            'Doar',
            'Vender',
            'Trocar',
            'Reutilizar',
            'Reciclar',
          ],
          suggestedDecision: 'Separar peças em bom estado para doação ou venda',
          suggestedExecution: 'Triar, lavar, dobrar e encaminhar ao destino escolhido',
          suggestedVerification: 'Confirmar que o guarda-roupa ficou só com o que é usado',
          preventionTip: 'Revisar o guarda-roupa a cada 6 meses (regra 1 entra, 1 sai).',
        );
      }
      if (cat == 'seiton') {
        return const SmartRecognition(
          categoryId: 'seiton',
          smartTip:
              'Deixe roupas de uso diário em local acessível e separe por categoria, cor ou frequência.',
          highlightedOptions: [
            'Organizar por frequência de utilização',
            'Separar por categorias',
            'Organizar por cor',
            'Utilizar divisórias',
            'Definir lugares fixos',
          ],
          suggestedDecision: 'Organizar roupas por frequência e categoria',
          suggestedExecution: 'Separar gavetas/cabides e aplicar divisórias',
          suggestedVerification: 'Conferir se qualquer peça é achada em segundos',
          preventionTip: 'Identificar prateleiras ou nichos para evitar mistura.',
        );
      }
      if (cat == 'seiso') {
        return const SmartRecognition(
          categoryId: 'seiso',
          smartTip:
              'Peças com manchas ou odor devem ser lavadas e bem secas antes de voltar ao armário.',
          highlightedOptions: [
            'Lavar',
            'Remover manchas',
            'Higienizar',
            'Eliminar fontes de sujeira',
          ],
          suggestedDecision: 'Lavar e higienizar peças e o interior do armário',
          suggestedExecution: 'Aplicar tira-manchas, lavar, secar bem e limpar prateleiras',
          suggestedVerification: 'Confirmar ausência de odor e manchas',
          preventionTip: 'Nunca guardar roupas úmidas e ventilar o armário semanalmente.',
        );
      }
    }

    if (text.contains('sapato') ||
        text.contains('tênis') ||
        text.contains('calcado') ||
        text.contains('calçado')) {
      return const SmartRecognition(
        categoryId: 'seiri',
        smartTip:
            'Calçados sem uso ocupam muito espaço. Avalie se valem conserto ou podem ser doados/reciclados.',
        highlightedOptions: [
          'Consertar',
          'Doar',
          'Reciclar',
          'Descartar corretamente',
        ],
        suggestedDecision: 'Separar calçados sem uso para conserto, doação ou descarte',
        suggestedExecution: 'Limpar os pares utilizáveis, separar danificados e liberar a sapateira',
        suggestedVerification: 'Conferir se restaram apenas pares em uso',
        preventionTip: 'Manter limite fixo de pares conforme espaço da sapateira.',
      );
    }

    if (text.contains('eletrôn') ||
        text.contains('celular') ||
        text.contains('notebook') ||
        text.contains('cabo') ||
        text.contains('computador')) {
      if (cat == 'seiso') {
        return const SmartRecognition(
          categoryId: 'seiso',
          smartTip:
              'Poeira em eletrônicos causa superaquecimento. Faça limpeza preventiva com o aparelho desligado.',
          highlightedOptions: [
            'Remover poeira',
            'Fazer manutenção preventiva',
            'Criar cronograma de limpeza',
          ],
          suggestedDecision: 'Realizar limpeza preventiva no equipamento',
          suggestedExecution: 'Desligar da tomada, remover poeira e limpar tela/teclado',
          suggestedVerification: 'Equipamento limpo e sem acúmulo de pó',
          preventionTip: 'Incluir limpeza leve semanal na rotina da estação de trabalho.',
        );
      }
      return const SmartRecognition(
        categoryId: 'seiri',
        smartTip:
            'Eletrônicos antigos têm valor de venda/conserto e não devem ir para o lixo comum.',
        highlightedOptions: [
          'Vender',
          'Doar',
          'Consertar',
          'Descartar corretamente',
        ],
        suggestedDecision: 'Vender, doar ou destinar eletrônico para ponto de coleta',
        suggestedExecution: 'Apagar dados pessoais, testar funcionamento e encaminhar',
        suggestedVerification: 'Confirmar remoção segura e liberação do espaço',
        preventionTip: 'Evitar guardar cabos sem saber a qual aparelho pertencem.',
      );
    }

    if (text.contains('papel') ||
        text.contains('documento') ||
        text.contains('arquivo') ||
        text.contains('digital')) {
      return SmartRecognition(
        categoryId: cat == 'seiton' ? 'seiton' : 'seiri',
        smartTip:
            'Papéis acumulados e arquivos duplicados atrasam buscas. Digitalize o essencial e padronize nomes.',
        highlightedOptions: cat == 'seiton'
            ? const [
                'Separar por categorias',
                'Padronizar nomes de arquivos',
                'Criar etiquetas',
                'Utilizar caixas organizadoras',
              ]
            : const [
                'Reciclar',
                'Guardar justificadamente',
                'Descartar corretamente',
              ],
        suggestedDecision: 'Organizar arquivos, digitalizar úteis e descartar/reciclar obsoletos',
        suggestedExecution: 'Separar documentos necessários, padronizar nomes e reciclar papéis antigos',
        suggestedVerification: 'Encontrar qualquer documento em menos de 30 segundos',
        preventionTip: 'Adotar revisão mensal de papéis e arquivos digitais.',
      );
    }

    if (text.contains('vazamento') ||
        text.contains('suj') ||
        text.contains('poeira') ||
        text.contains('limp') ||
        text.contains('mancha')) {
      return const SmartRecognition(
        categoryId: 'seiso',
        smartTip:
            'Não basta limpar uma vez: identifique e elimine a fonte da sujeira para evitar retrabalho.',
        highlightedOptions: [
          'Limpar imediatamente',
          'Eliminar fontes de sujeira',
          'Consertar vazamentos',
          'Criar cronograma de limpeza',
        ],
        suggestedDecision: 'Limpar o local e eliminar a fonte recorrente da sujeira',
        suggestedExecution: 'Executar limpeza completa, reparar o foco e definir checklist',
        suggestedVerification: 'Verificar se o ambiente permanece limpo após 7 dias',
        preventionTip: 'Definir checklist rápido de limpeza diária.',
      );
    }

    switch (cat) {
      case 'seiri':
        return SmartRecognition(
          categoryId: 'seiri',
          smartTip:
              'Pergunte-se: "Isso tem finalidade hoje?". Se não tiver, escolha o melhor destino na lista abaixo.',
          highlightedOptions: optionsFor('seiri').take(5).toList(),
          suggestedDecision: 'Remover itens desnecessários da área',
          suggestedExecution: 'Separar por destino (doar, vender, reciclar ou descartar)',
          suggestedVerification: 'Confirmar que apenas itens necessários permaneceram',
          preventionTip: 'Fazer triagem rápida mensal antes de adquirir novos itens.',
        );
      case 'seiton':
        return SmartRecognition(
          categoryId: 'seiton',
          smartTip:
              'Defina um lugar fixo, identificado com etiqueta e fácil de acessar conforme a frequência de uso.',
          highlightedOptions: optionsFor('seiton').take(5).toList(),
          suggestedDecision: 'Definir lugar fixo e identificação visual',
          suggestedExecution: 'Separar por categoria/frequência e criar etiquetas',
          suggestedVerification: 'Confirmar que qualquer pessoa encontra o item facilmente',
          preventionTip: 'Devolver cada objeto ao lugar logo após o uso.',
        );
      case 'seiso':
        return SmartRecognition(
          categoryId: 'seiso',
          smartTip:
              'Limpeza é inspeção: identifique a causa da sujeira para prevenir novos acúmulos.',
          highlightedOptions: optionsFor('seiso').take(5).toList(),
          suggestedDecision: 'Limpar e eliminar fontes de sujeira',
          suggestedExecution: 'Higienizar o ambiente e criar cronograma de limpeza',
          suggestedVerification: 'Confirmar ambiente limpo e conservado',
          preventionTip: 'Criar checklist de limpeza com responsável definido.',
        );
      case 'seiketsu':
        return SmartRecognition(
          categoryId: 'seiketsu',
          smartTip:
              'Fotografias de referência e etiquetas padronizadas mantêm o mesmo padrão para todos.',
          highlightedOptions: optionsFor('seiketsu').take(5).toList(),
          suggestedDecision: 'Criar padrão visual e procedimento simples',
          suggestedExecution: 'Fotografar o padrão correto, criar etiquetas e checklist',
          suggestedVerification: 'Confirmar que todos seguem o mesmo padrão',
          preventionTip: 'Revisar os padrões periodicamente com a equipe/casa.',
        );
      default:
        return SmartRecognition(
          categoryId: 'shitsuke',
          smartTip:
              'Disciplina vem de rotina simples, lembretes e acompanhamento contínuo dos resultados.',
          highlightedOptions: optionsFor('shitsuke').take(5).toList(),
          suggestedDecision: 'Criar rotina e acompanhamento periódico',
          suggestedExecution: 'Definir lembretes, responsáveis e metas semanais',
          suggestedVerification: 'Comparar resultados com a auditoria anterior',
          preventionTip: 'Reconhecer boas práticas e tratar desvios recorrentes na raiz.',
        );
    }
  }

  static String detectSenseId(String text) {
    final t = text.toLowerCase();
    if (t.contains('acumul') ||
        t.contains('desnecess') ||
        t.contains('velh') ||
        t.contains('não uso') ||
        t.contains('nao uso') ||
        t.contains('vencid') ||
        t.contains('quebrad') ||
        t.contains('duplicad')) {
      return 'seiri';
    }
    if (t.contains('desorgan') ||
        t.contains('mistur') ||
        t.contains('espalhad') ||
        t.contains('bagun') ||
        t.contains('lugar') ||
        t.contains('estoque') ||
        t.contains('encontrar')) {
      return 'seiton';
    }
    if (t.contains('limp') ||
        t.contains('suj') ||
        t.contains('poeira') ||
        t.contains('mancha') ||
        t.contains('odor') ||
        t.contains('cheiro') ||
        t.contains('vazamento') ||
        t.contains('higiene')) {
      return 'seiso';
    }
    if (t.contains('padrão') ||
        t.contains('padrao') ||
        t.contains('padron') ||
        t.contains('diferente') ||
        t.contains('etiqueta') ||
        t.contains('procedimento') ||
        t.contains('regra') ||
        t.contains('checklist')) {
      return 'seiketsu';
    }
    if (t.contains('mant') ||
        t.contains('rotina') ||
        t.contains('hábito') ||
        t.contains('habito') ||
        t.contains('disciplin') ||
        t.contains('atras') ||
        t.contains('repet') ||
        t.contains('seguem') ||
        t.contains('volta')) {
      return 'shitsuke';
    }
    return 'seiri';
  }
}
