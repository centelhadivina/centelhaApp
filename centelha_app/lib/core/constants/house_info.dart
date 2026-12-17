class ContactSectionInfo {
  const ContactSectionInfo({
    required this.title,
    required this.subtitle,
    required this.details,
    this.phone,
    this.email,
    this.schedule,
  });

  final String title;
  final String subtitle;
  final String details;
  final String? phone;
  final String? email;
  final String? schedule;
}

/// Dados institucionais fixos exibidos na tela de Ajuda.
/// Atualize os contatos/nomes abaixo sempre que houver mudança na diretoria.
class HouseInfo {
  const HouseInfo._();

  static const String houseName = 'A Centelha Divina';
  static const String houseTagline = 'Missão Religiosa Umbandista';
  static const String websiteUrl = 'https://www.centelha.org.br/';
  static const String websiteDisplay = 'www.centelha.org.br';

  /// Número no formato internacional (DDI + DDD + número, somente dígitos)
  static const String whatsappNumber = '5521982560826';
  static const String whatsappDisplay = '(21) 98256-0826';
  static const String whatsappDefaultMessage =
      'Olá! Gostaria de falar com a secretaria da Centelha Divina pelo aplicativo.';

  static const ContactSectionInfo houseData = ContactSectionInfo(
    title: 'Dados da Casa',
    subtitle: 'Sede & Núcleos (CCU / CPO)',
    details:
        'A Centelha Divina — Missão Religiosa Umbandista.\n'
        'Casa do Caboclo Ubirajara (CCU) • Rua João Rego, 265, Olaria, Rio de Janeiro - RJ.',
    phone: '(21) 98256-0826',
    schedule: 'Consulte o calendário na tela inicial para dias e horários das sessões.',
  );

  static const ContactSectionInfo secretariat = ContactSectionInfo(
    title: 'Secretaria',
    subtitle: 'Atendimento aos Médiuns e Consulentes',
    details:
        'Atualização cadastral, informações sobre cursos, batismos, festas e agendamentos.',
    phone: '(21) 98256-0826',
    email: 'secretaria@centelha.org.br',
    schedule: 'Atendimento via WhatsApp e presencialmente nos dias de sessão.',
  );

  static const ContactSectionInfo finance = ContactSectionInfo(
    title: 'Financeiro',
    subtitle: 'Tesouraria & Contribuições',
    details:
        'Dúvidas sobre mensalidades, contribuições voluntárias, doações e comprovantes.',
    phone: '(21) 98256-0826',
    email: 'financeiro@centelha.org.br',
    schedule: 'Atendimento pela tesouraria nos dias de trabalho ou via secretaria.',
  );

  static const ContactSectionInfo president = ContactSectionInfo(
    title: 'Presidente',
    subtitle: 'Diretoria Executiva',
    details:
        'Presidência da Missão Religiosa Umbandista A Centelha Divina.\n'
        'Contato institucional canalizado pela Secretaria Geral.',
    phone: '(21) 98256-0826',
  );

  static const ContactSectionInfo vicePresident = ContactSectionInfo(
    title: 'Vice-Presidente',
    subtitle: 'Diretoria Executiva',
    details:
        'Vice-Presidência da Missão Religiosa Umbandista A Centelha Divina.\n'
        'Contato institucional canalizado pela Secretaria Geral.',
    phone: '(21) 98256-0826',
  );
}
