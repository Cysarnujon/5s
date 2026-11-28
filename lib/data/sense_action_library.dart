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
      'Doar para alguém',
      'Vender pela internet',
      'Vender em brechó',
      'Trocar com outras pessoas',
      'Reciclar o tecido / material',
      'Reutilizar como pano de limpeza',
      'Transformar em outro produto',
      'Consertar para voltar a usar',
      'Guardar para uso futuro (com motivo)',
      'Descartar corretamente',
      'Devolver ao proprietário',
    ],
    'seiton': [
      'Criar um local específico',
      'Separar por categoria',
      'Separar por tamanho',
      'Separar por cor',
      'Organizar por frequência de utilização',
      'Colocar etiquetas de identificação',
      'Utilizar caixas organizadoras',
      'Utilizar divisórias',
      'Criar identificação visual',
      'Definir um lugar fixo',
      'Reorganizar os espaços',
      'Criar um mapa de localização',
    ],
    'seiso': [
      'Lavar imediatamente',
      'Remover manchas',
      'Desinfetar, quando apropriado',
      'Secar corretamente',
      'Higienizar o local de armazenamento',
      'Eliminar a origem da sujeira',
      'Fazer limpeza preventiva',
      'Criar cronograma de limpeza',
      'Definir responsável pela limpeza',
      'Substituir materiais danificados',
      'Solicitar limpeza especializada',
      'Registrar antes e depois',
    ],
    'seiketsu': [
      'Criar um padrão de organização',
      'Criar instruções visuais',
      'Criar etiquetas',
      'Criar um checklist',
      'Definir regras de armazenamento',
      'Criar procedimentos',
      'Definir frequência de verificação',
      'Criar calendário de manutenção',
      'Definir responsáveis',
      'Criar modelo de organização',
      'Fotografar o padrão correto',
      'Criar indicadores de acompanhamento',
    ],
    'shitsuke': [
      'Criar hábito diário de organização',
      'Criar lembretes',
      'Estabelecer horários',
      'Criar rotina semanal',
      'Definir responsáveis',
      'Fazer auditorias periódicas',
      'Acompanhar cumprimento das regras',
      'Criar metas',
      'Realizar treinamentos',
      'Fazer reuniões de acompanhamento',
      'Reconhecer boas práticas',
      'Criar plano de correção',
      'Comparar resultados anteriores',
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
        return '1. Seiri – Utilização';
      case 'seiton':
        return '2. Seiton – Organização';
      case 'seiso':
        return '3. Seiso – Limpeza';
      case 'seiketsu':
        return '4. Seiketsu – Padronização';
      case 'shitsuke':
        return '5. Shitsuke – Disciplina';
      default:
        return 'Critério Personalizado';
    }
  }

  static SmartRecognition recognizeSituation(
    String inputText, {
    String? forcedCategoryId,
  }) {
    final text = inputText.toLowerCase().trim();
    final cat = forcedCategoryId ?? detectSenseId(text);

    // Reconhecimento específico de itens/situações
    if (text.contains('camisa') ||
        text.contains('roupa') ||
        text.contains('blusa') ||
        text.contains('calça')) {
      if (cat == 'seiri') {
        return const SmartRecognition(
          categoryId: 'seiri',
          smartTip:
              'Antes de descartar, verifique se as peças estão em condições de doação, venda em brechó ou reutilização.',
          highlightedOptions: [
            'Doar para alguém',
            'Vender em brechó',
            'Vender pela internet',
            'Reutilizar como pano de limpeza',
            'Reciclar o tecido / material',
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
              'Deixe roupas de uso diário na altura dos olhos e separe por categoria, cor ou frequência.',
          highlightedOptions: [
            'Organizar por frequência de utilização',
            'Separar por categoria',
            'Separar por cor',
            'Utilizar divisórias',
            'Definir um lugar fixo',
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
              'Peças com manchas ou odor devem ser higienizadas e bem secas antes de voltar ao armário para não contaminar outras.',
          highlightedOptions: [
            'Lavar imediatamente',
            'Remover manchas',
            'Secar corretamente',
            'Higienizar o local de armazenamento',
          ],
          suggestedDecision: 'Lavar e higienizar peças e o interior do armário',
          suggestedExecution: 'Aplicar tira-manchas, lavar, secar ao sol/ventilado e limpar prateleiras',
          suggestedVerification: 'Confirmar ausência de odor e manchas',
          preventionTip: 'Nunca guardar roupas úmidas e ventilar o armário semanalmente.',
        );
      }
    }

    if (text.contains('sapato') || text.contains('tênis') || text.contains('calcado') || text.contains('calçado')) {
      return const SmartRecognition(
        categoryId: 'seiri',
        smartTip:
            'Calçados sem uso ocupam muito espaço. Avalie se valem conserto ou podem ser doados.',
        highlightedOptions: [
          'Consertar para voltar a usar',
          'Doar para alguém',
          'Reciclar o tecido / material',
          'Descartar corretamente',
        ],
        suggestedDecision: 'Separar calçados sem uso para conserto, doação ou descarte',
        suggestedExecution: 'Limpar os pares utilizáveis, separar os danificados e liberar a sapateira',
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
              'Poeira em eletrônicos causa superaquecimento. Use pano seco/álcool isopropílico com o aparelho desligado.',
          highlightedOptions: [
            'Fazer limpeza preventiva',
            'Eliminar a origem da sujeira',
            'Criar cronograma de limpeza',
          ],
          suggestedDecision: 'Realizar limpeza técnica preventiva no equipamento',
          suggestedExecution: 'Desligar da tomada, remover poeira das saídas de ar e limpar tela/teclado',
          suggestedVerification: 'Equipamento limpo e sem acúmulo de pó',
          preventionTip: 'Incluir limpeza leve semanal na rotina da estação de trabalho.',
        );
      }
      return const SmartRecognition(
        categoryId: 'seiri',
        smartTip:
            'Eletrônicos antigos têm valor de revenda/reparo e nunca devem ir para o lixo comum por causa dos metais.',
        highlightedOptions: [
          'Vender pela internet',
          'Doar para alguém',
          'Consertar para voltar a usar',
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
            'Papéis acumulados e arquivos duplicados consomem tempo de busca. Digitalize o essencial e padronize nomes.',
        highlightedOptions: cat == 'seiton'
            ? [
                'Separar por categoria',
                'Colocar etiquetas de identificação',
                'Utilizar caixas organizadoras',
                'Criar um mapa de localização',
              ]
            : [
                'Reciclar o tecido / material',
                'Guardar para uso futuro (com motivo)',
                'Descartar corretamente',
              ],
        suggestedDecision: 'Digitalizar documentos úteis, organizar pastas e reciclar papéis obsoletos',
        suggestedExecution: 'Escanear documentos importantes, nomear com padrão Data_Assunto e reciclar o restante',
        suggestedVerification: 'Encontrar qualquer documento em menos de 30 segundos',
        preventionTip: 'Adotar regra de "papel zero" e revisão mensal da pasta Downloads.',
      );
    }

    if (text.contains('ferramenta') ||
        text.contains('estoque') ||
        text.contains('almoxarifado') ||
        text.contains('material')) {
      return SmartRecognition(
        categoryId: cat,
        smartTip:
            'Em ferramentas e estoques, a gestão visual (etiquetas, painel de sombras e local fixo) reduz drasticamente perdas e tempo de procura.',
        highlightedOptions: optionsFor(cat).take(5).toList(),
        suggestedDecision: 'Definir local fixo e identificação visual para materiais/estoque',
        suggestedExecution: 'Triar itens sem uso, agrupar por categoria/frequência e aplicar etiquetas',
        suggestedVerification: 'Validar com a equipe se todos localizam os itens sem dúvida',
        preventionTip: 'Criar padrão fotográfico do posto ideal e auditar semanalmente.',
      );
    }

    if (text.contains('alimento') || text.contains('vencid') || text.contains('geladeira')) {
      return const SmartRecognition(
        categoryId: 'seiri',
        smartTip:
            'Alimentos vencidos oferecem risco à saúde e devem ser descartados imediatamente, higienizando a prateleira.',
        highlightedOptions: [
          'Descartar corretamente',
          'Guardar para uso futuro (com motivo)',
        ],
        suggestedDecision: 'Descartar itens vencidos e organizar os válidos por validade (PVPS)',
        suggestedExecution: 'Retirar vencidos, limpar prateleira e colocar os mais próximos do vencimento na frente',
        suggestedVerification: 'Nenhum item vencido restante',
        preventionTip: 'Checar validades semanalmente antes das compras.',
      );
    }

    if (text.contains('vazamento') ||
        text.contains('suja') ||
        text.contains('sujeira') ||
        text.contains('poeira') ||
        text.contains('limp') ||
        text.contains('mancha')) {
      return const SmartRecognition(
        categoryId: 'seiso',
        smartTip:
            'Não basta limpar uma vez: identifique e bloqueie a fonte da sujeira para reduzir retrabalho.',
        highlightedOptions: [
          'Eliminar a origem da sujeira',
          'Fazer limpeza preventiva',
          'Criar cronograma de limpeza',
          'Registrar antes e depois',
        ],
        suggestedDecision: 'Limpar o local e bloquear a fonte recorrente da sujeira',
        suggestedExecution: 'Executar limpeza completa, reparar/proteger o foco e registrar foto antes/depois',
        suggestedVerification: 'Verificar se o ambiente permanece limpo após 7 dias',
        preventionTip: 'Definir checklist rápido de 5 minutos ao fim do turno/dia.',
      );
    }

    // Fallback inteligente por senso
    switch (cat) {
      case 'seiri':
        return SmartRecognition(
          categoryId: 'seiri',
          smartTip:
              'Pergunte-se: "Usei isso nos últimos meses? Faz falta hoje?". Se não, escolha um destino útil abaixo.',
          highlightedOptions: optionsFor('seiri').take(5).toList(),
          suggestedDecision: 'Remover itens desnecessários da área',
          suggestedExecution: 'Separar por destino (doar, vender, reciclar ou descartar)',
          suggestedVerification: 'Confirmar que apenas itens necessários permaneceram',
          preventionTip: 'Fazer triagem rápida mensal antes de comprar novos itens.',
        );
      case 'seiton':
        return SmartRecognition(
          categoryId: 'seiton',
          smartTip:
              'Defina um endereço fixo, fácil de enxergar e próximo de quem usa.',
          highlightedOptions: optionsFor('seiton').take(5).toList(),
          suggestedDecision: 'Definir local fixo e identificação visual',
          suggestedExecution: 'Agrupar por categoria/frequência e aplicar etiquetas',
          suggestedVerification: 'Testar se qualquer pessoa encontra e guarda no mesmo lugar',
          preventionTip: 'Devolver cada item imediatamente após o uso.',
        );
      case 'seiso':
        return SmartRecognition(
          categoryId: 'seiso',
          smartTip:
              'Limpeza é inspeção: aproveite para checar desgastes, vazamentos e pontos de melhoria.',
          highlightedOptions: optionsFor('seiso').take(5).toList(),
          suggestedDecision: 'Executar limpeza e eliminar fonte de sujeira',
          suggestedExecution: 'Higienizar local/equipamento e definir rotina preventiva',
          suggestedVerification: 'Comparar foto do antes e depois',
          preventionTip: 'Criar cronograma simples com responsável definido.',
        );
      case 'seiketsu':
        return SmartRecognition(
          categoryId: 'seiketsu',
          smartTip:
              'Padronização evita que cada pessoa faça de um jeito. Fotos do "padrão ideal" funcionam melhor que textos longos.',
          highlightedOptions: optionsFor('seiketsu').take(5).toList(),
          suggestedDecision: 'Criar padrão visual e checklist de verificação',
          suggestedExecution: 'Fotografar o modelo ideal, criar etiquetas e publicar regras simples',
          suggestedVerification: 'Confirmar que todos seguem o mesmo padrão',
          preventionTip: 'Revisar padrões quando houver mudança de layout ou equipe.',
        );
      default:
        return SmartRecognition(
          categoryId: 'shitsuke',
          smartTip:
              'Disciplina nasce de rotina curta, lembretes visíveis e acompanhamento sem punição.',
          highlightedOptions: optionsFor('shitsuke').take(5).toList(),
          suggestedDecision: 'Estabelecer rotina semanal e acompanhamento contínuo',
          suggestedExecution: 'Definir horários fixos, lembretes e auditar periodicamente',
          suggestedVerification: 'Comparar nota atual com a auditoria anterior',
          preventionTip: 'Reconhecer boas práticas e corrigir desvios logo no início.',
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
        t.contains('sobrando') ||
        t.contains('duplicad') ||
        t.contains('lixo')) {
      return 'seiri';
    }
    if (t.contains('desorgan') ||
        t.contains('mistur') ||
        t.contains('espalhad') ||
        t.contains('bagun') ||
        t.contains('lugar') ||
        t.contains('estoque') ||
        t.contains('achar') ||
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
