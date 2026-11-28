import 'package:flutter/material.dart';

class AreaGroup {
  final String id;
  final String name;
  final List<String> environments;

  const AreaGroup({
    required this.id,
    required this.name,
    required this.environments,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'environments': environments,
      };

  factory AreaGroup.fromJson(Map<String, dynamic> json) => AreaGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        environments: List<String>.from(json['environments'] as List? ?? []),
      );
}

class OrgCategory {
  final String id;
  final String name;
  final String subtitle;
  final int colorValue;
  final String iconKey;
  final List<AreaGroup> areas;
  final bool isCustom;
  final String? defaultLocal;
  final String? description;
  final String? defaultResponsible;
  final String? beforePhotoPath;

  const OrgCategory({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.colorValue,
    required this.iconKey,
    required this.areas,
    this.isCustom = false,
    this.defaultLocal,
    this.description,
    this.defaultResponsible,
    this.beforePhotoPath,
  });

  Color get color => Color(colorValue);

  IconData get icon {
    switch (iconKey) {
      case 'person':
        return Icons.person;
      case 'work':
        return Icons.work;
      case 'computer':
        return Icons.devices;
      case 'money':
        return Icons.account_balance_wallet;
      case 'project':
        return Icons.account_tree;
      default:
        return Icons.category;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'colorValue': colorValue,
        'iconKey': iconKey,
        'areas': areas.map((a) => a.toJson()).toList(),
        'isCustom': isCustom,
        'defaultLocal': defaultLocal,
        'description': description,
        'defaultResponsible': defaultResponsible,
        'beforePhotoPath': beforePhotoPath,
      };

  factory OrgCategory.fromJson(Map<String, dynamic> json) => OrgCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        subtitle: json['subtitle'] as String,
        colorValue: json['colorValue'] as int,
        iconKey: (json['iconKey'] as String?) ?? 'other',
        areas: (json['areas'] as List<dynamic>)
            .map((e) => AreaGroup.fromJson(e as Map<String, dynamic>))
            .toList(),
        isCustom: (json['isCustom'] as bool?) ?? true,
        defaultLocal: json['defaultLocal'] as String?,
        description: json['description'] as String?,
        defaultResponsible: json['defaultResponsible'] as String?,
        beforePhotoPath: json['beforePhotoPath'] as String?,
      );
}

class AreaSelectionResult {
  final String categoryId;
  final String categoryName;
  final String areaName;
  final String environmentName;
  final String specificLocal;
  final String responsible;
  final String description;
  final String? beforePhotoPath;

  const AreaSelectionResult({
    required this.categoryId,
    required this.categoryName,
    required this.areaName,
    required this.environmentName,
    this.specificLocal = '',
    this.responsible = '',
    this.description = '',
    this.beforePhotoPath,
  });

  String get formattedAreaTitle {
    final base = '$categoryName › $environmentName';
    if (specificLocal.trim().isNotEmpty) {
      return '$base (${specificLocal.trim()})';
    }
    return base;
  }
}

class AreaHierarchyData {
  static const List<OrgCategory> builtInCategories = [
    OrgCategory(
      id: 'pessoal',
      name: 'Pessoal',
      subtitle: 'Casa, rotina, estudos e família',
      colorValue: 0xFF1D84F2,
      iconKey: 'person',
      areas: [
        AreaGroup(
          id: 'p_casa',
          name: '1.1 Casa e ambientes domésticos',
          environments: [
            'Sala de estar',
            'Sala de jantar',
            'Quarto principal',
            'Quarto das crianças',
            'Quarto de hóspedes',
            'Cozinha',
            'Despensa',
            'Banheiro social',
            'Banheiro da suíte',
            'Lavanderia',
            'Área de serviço',
            'Garagem',
            'Quintal',
            'Jardim',
            'Varanda',
            'Sacada',
            'Corredores',
            'Escadas',
            'Hall de entrada',
            'Depósito doméstico',
            'Sótão',
            'Porão',
            'Área de churrasco',
            'Escritório doméstico',
            'Cantinho de estudos',
            'Espaço de lazer',
          ],
        ),
        AreaGroup(
          id: 'p_objetos',
          name: '1.2 Objetos e pertences pessoais',
          environments: [
            'Roupas',
            'Calçados',
            'Acessórios',
            'Bolsas e mochilas',
            'Documentos pessoais',
            'Produtos de higiene',
            'Produtos de beleza',
            'Medicamentos e primeiros socorros',
            'Ferramentas',
            'Eletrônicos',
            'Cabos e carregadores',
            'Livros e revistas',
            'Brinquedos',
            'Utensílios domésticos',
            'Equipamentos esportivos',
            'Objetos sentimentais',
            'Itens sem utilização',
          ],
        ),
        AreaGroup(
          id: 'p_estudos',
          name: '1.3 Estudos e aprendizagem',
          environments: [
            'Mesa de estudos',
            'Materiais escolares',
            'Livros',
            'Cadernos',
            'Apostilas',
            'Cursos online',
            'Cursos presenciais',
            'Anotações',
            'Exercícios',
            'Biblioteca pessoal',
            'Planejamento de estudos',
            'Cronograma de aprendizagem',
            'Área de pesquisa',
            'Projetos de aprendizagem',
          ],
        ),
        AreaGroup(
          id: 'p_rotina',
          name: '1.4 Rotina e organização pessoal',
          environments: [
            'Rotina matinal',
            'Rotina noturna',
            'Hábitos diários',
            'Tarefas domésticas',
            'Agenda pessoal',
            'Compromissos',
            'Organização semanal',
            'Organização mensal',
            'Gestão do tempo',
            'Sono e descanso',
            'Atividades físicas',
            'Alimentação',
            'Cuidados pessoais',
            'Organização familiar',
          ],
        ),
        AreaGroup(
          id: 'p_familia',
          name: '1.5 Família e convivência',
          environments: [
            'Organização dos filhos',
            'Materiais escolares das crianças',
            'Brinquedos infantis',
            'Roupas infantis',
            'Rotina familiar',
            'Responsabilidades domésticas',
            'Documentos familiares',
            'Planejamento de passeios',
            'Organização de eventos familiares',
          ],
        ),
        AreaGroup(
          id: 'p_lazer',
          name: '1.6 Lazer e hobbies',
          environments: [
            'Música',
            'Produção musical',
            'Instrumentos musicais',
            'Jogos',
            'Filmes e séries',
            'Coleções',
            'Fotografia',
            'Esportes',
            'Artesanato',
            'Leitura',
            'Entretenimento',
          ],
        ),
      ],
    ),
    OrgCategory(
      id: 'profissional',
      name: 'Profissional',
      subtitle: 'Produção, escritório e estoque',
      colorValue: 0xFF1DB954,
      iconKey: 'work',
      areas: [
        AreaGroup(
          id: 'pr_producao',
          name: '2.1 Produção e fabricação',
          environments: [
            'Linha de produção',
            'Postos de trabalho',
            'Máquinas e equipamentos',
            'Bancadas de produção',
            'Ferramentas de operação',
            'Matéria-prima',
            'Produtos em fabricação',
            'Produtos acabados',
            'Área de embalagem',
            'Área de montagem',
            'Área de inspeção',
            'Área de expedição',
            'Área de manutenção',
            'Área de descarte',
          ],
        ),
        AreaGroup(
          id: 'pr_escritorio',
          name: '2.2 Escritório e administrativo',
          environments: [
            'Recepção',
            'Sala administrativa',
            'Mesa de trabalho',
            'Arquivos físicos',
            'Documentos',
            'Sala de reuniões',
            'Sala da gerência',
            'Recursos humanos',
            'Departamento financeiro',
            'Departamento comercial',
            'Atendimento ao cliente',
            'Impressoras e equipamentos',
            'Materiais de escritório',
          ],
        ),
        AreaGroup(
          id: 'pr_estoque',
          name: '2.3 Estoque e almoxarifado',
          environments: [
            'Recebimento de materiais',
            'Armazenamento',
            'Prateleiras',
            'Porta-paletes',
            'Controle de inventário',
            'Separação de pedidos',
            'Expedição',
            'Ferramentas',
            'Peças de reposição',
            'Materiais de consumo',
            'Produtos vencidos',
            'Materiais obsoletos',
            'Área de devoluções',
          ],
        ),
        AreaGroup(
          id: 'pr_manutencao',
          name: '2.4 Manutenção e ferramentas',
          environments: [
            'Oficina',
            'Bancadas',
            'Ferramentas manuais',
            'Ferramentas elétricas',
            'Equipamentos de proteção',
            'Peças de reposição',
            'Lubrificantes',
            'Materiais de limpeza',
            'Equipamentos de manutenção',
            'Plano de manutenção preventiva',
          ],
        ),
        AreaGroup(
          id: 'pr_seguranca',
          name: '2.5 Segurança e qualidade',
          environments: [
            'Equipamentos de proteção individual',
            'Sinalização',
            'Rotas de fuga',
            'Extintores',
            'Primeiros socorros',
            'Inspeção de máquinas',
            'Controle de qualidade',
            'Área de não conformidades',
            'Procedimentos de segurança',
          ],
        ),
        AreaGroup(
          id: 'pr_comercio',
          name: '2.6 Comércio e atendimento',
          environments: [
            'Loja',
            'Balcão de atendimento',
            'Caixa',
            'Vitrine',
            'Estoque de loja',
            'Área de vendas',
            'Depósito',
            'Atendimento ao cliente',
            'Área de devoluções',
          ],
        ),
        AreaGroup(
          id: 'pr_alimentacao',
          name: '2.7 Alimentação e cozinha profissional',
          environments: [
            'Cozinha industrial',
            'Padaria',
            'Pizzaria',
            'Restaurante',
            'Área de preparação',
            'Área de cocção',
            'Câmara fria',
            'Estoque de alimentos',
            'Área de lavagem',
            'Balcões',
            'Equipamentos',
            'Utensílios',
          ],
        ),
      ],
    ),
    OrgCategory(
      id: 'digital',
      name: 'Digital',
      subtitle: 'Celular, computador e nuvem',
      colorValue: 0xFF00ACC1,
      iconKey: 'computer',
      areas: [
        AreaGroup(
          id: 'd_pc',
          name: '3.1 Computador',
          environments: [
            'Área de trabalho',
            'Pastas',
            'Arquivos',
            'Downloads',
            'Documentos',
            'Imagens',
            'Vídeos',
            'Áudios',
            'Programas instalados',
            'Arquivos duplicados',
            'Lixeira',
            'Backup',
          ],
        ),
        AreaGroup(
          id: 'd_celular',
          name: '3.2 Celular',
          environments: [
            'Aplicativos',
            'Tela inicial',
            'Pastas de aplicativos',
            'Fotos',
            'Vídeos',
            'Downloads',
            'Documentos',
            'Contatos',
            'Mensagens',
            'Notificações',
            'Armazenamento',
            'Configurações',
          ],
        ),
        AreaGroup(
          id: 'd_internet',
          name: '3.3 Internet e navegação',
          environments: [
            'Favoritos',
            'Histórico',
            'Abas abertas',
            'Sites salvos',
            'Senhas',
            'Contas online',
            'Extensões',
            'Canais inscritos',
            'Listas de leitura',
          ],
        ),
        AreaGroup(
          id: 'd_nuvem',
          name: '3.4 Armazenamento em nuvem',
          environments: [
            'Google Drive',
            'OneDrive',
            'Nextcloud',
            'Dropbox',
            'Documentos compartilhados',
            'Fotos',
            'Vídeos',
            'Backups',
            'Pastas sincronizadas',
          ],
        ),
        AreaGroup(
          id: 'd_comunicacao',
          name: '3.5 Comunicação digital',
          environments: [
            'E-mails',
            'Caixa de entrada',
            'Anexos',
            'WhatsApp',
            'Telegram',
            'Grupos',
            'Conversas',
            'Redes sociais',
            'Mensagens pendentes',
          ],
        ),
        AreaGroup(
          id: 'd_producao',
          name: '3.6 Produção digital',
          environments: [
            'Projetos de programação',
            'Códigos-fonte',
            'Repositórios GitHub',
            'Aplicativos APK',
            'Projetos de design',
            'Projetos de áudio',
            'Projetos de vídeo',
            'Inteligências artificiais',
            'Prompts',
            'Bancos de dados',
          ],
        ),
      ],
    ),
    OrgCategory(
      id: 'financeiro',
      name: 'Financeiro',
      subtitle: 'Contas, orçamento e investimentos',
      colorValue: 0xFFFBC02D,
      iconKey: 'money',
      areas: [
        AreaGroup(
          id: 'f_pessoal',
          name: '4.1 Finanças pessoais',
          environments: [
            'Contas bancárias',
            'Cartões de crédito',
            'Contas a pagar',
            'Contas a receber',
            'Despesas fixas',
            'Despesas variáveis',
            'Compras',
            'Assinaturas',
            'Dívidas',
            'Empréstimos',
          ],
        ),
        AreaGroup(
          id: 'f_planejamento',
          name: '4.2 Planejamento financeiro',
          environments: [
            'Orçamento mensal',
            'Planejamento anual',
            'Controle de gastos',
            'Metas financeiras',
            'Reserva de emergência',
            'Planejamento de compras',
            'Planejamento familiar',
          ],
        ),
        AreaGroup(
          id: 'f_investimentos',
          name: '4.3 Investimentos',
          environments: [
            'Renda fixa',
            'Ações',
            'Fundos imobiliários',
            'ETFs',
            'Tesouro Direto',
            'Dividendos',
            'Carteira de investimentos',
            'Estudos financeiros',
          ],
        ),
        AreaGroup(
          id: 'f_docs',
          name: '4.4 Documentação financeira',
          environments: [
            'Notas fiscais',
            'Comprovantes',
            'Recibos',
            'Extratos bancários',
            'Contratos',
            'Declarações',
            'Garantias',
            'Documentos de compras',
          ],
        ),
      ],
    ),
    OrgCategory(
      id: 'projetos',
      name: 'Projetos e Processos',
      subtitle: 'Tarefas, PDCA e melhorias',
      colorValue: 0xFF7B2CBF,
      iconKey: 'project',
      areas: [
        AreaGroup(
          id: 'pp_gestao',
          name: '5.1 Gestão de projetos',
          environments: [
            'Ideias',
            'Projetos em andamento',
            'Projetos futuros',
            'Projetos concluídos',
            'Planejamento',
            'Cronogramas',
            'Recursos',
            'Responsabilidades',
            'Entregas',
            'Pendências',
          ],
        ),
        AreaGroup(
          id: 'pp_processos',
          name: '5.2 Processos e atividades',
          environments: [
            'Processos diários',
            'Processos semanais',
            'Processos mensais',
            'Processos operacionais',
            'Processos administrativos',
            'Procedimentos',
            'Instruções de trabalho',
            'Checklists',
            'Fluxogramas',
            'Documentação',
          ],
        ),
        AreaGroup(
          id: 'pp_melhoria',
          name: '5.3 Melhoria contínua',
          environments: [
            'Auditoria 5S',
            'Ciclo PDCA',
            'Identificação de problemas',
            'Análise de causas',
            'Plano de ação',
            'Indicadores',
            'Padronização',
            'Acompanhamento',
            'Verificação de resultados',
          ],
        ),
        AreaGroup(
          id: 'pp_conhecimento',
          name: '5.4 Gestão de conhecimento',
          environments: [
            'Ideias e sugestões',
            'Anotações',
            'Aprendizados',
            'Manuais',
            'Tutoriais',
            'Referências',
            'Banco de soluções',
            'Lições aprendidas',
          ],
        ),
      ],
    ),
    OrgCategory(
      id: 'outros',
      name: 'Outros',
      subtitle: 'Saúde, veículos e negócios',
      colorValue: 0xFFE53935,
      iconKey: 'other',
      areas: [
        AreaGroup(
          id: 'o_saude',
          name: '6.1 Saúde e bem-estar',
          environments: [
            'Consultas e exames',
            'Documentos de saúde',
            'Medicamentos',
            'Atividades físicas',
            'Alimentação',
            'Cuidados pessoais',
          ],
        ),
        AreaGroup(
          id: 'o_veiculos',
          name: '6.2 Veículos e transporte',
          environments: [
            'Carro',
            'Moto',
            'Bicicleta',
            'Documentação',
            'Manutenção',
            'Ferramentas',
            'Acessórios',
            'Limpeza',
          ],
        ),
        AreaGroup(
          id: 'o_ambiente',
          name: '6.3 Meio ambiente e sustentabilidade',
          environments: [
            'Separação de resíduos',
            'Reciclagem',
            'Reutilização',
            'Economia de água',
            'Economia de energia',
            'Descarte correto',
            'Consumo consciente',
          ],
        ),
        AreaGroup(
          id: 'o_negocios',
          name: '6.4 Negócios e empreendedorismo',
          environments: [
            'Planejamento empresarial',
            'Produtos',
            'Serviços',
            'Fornecedores',
            'Clientes',
            'Marketing',
            'Vendas',
            'Estoque',
            'Financeiro empresarial',
            'Documentação empresarial',
          ],
        ),
      ],
    ),
  ];
}
