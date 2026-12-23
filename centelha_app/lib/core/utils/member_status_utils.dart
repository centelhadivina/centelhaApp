class MemberStatusUtils {
  const MemberStatusUtils._();

  static String _normalize(String? value) {
    if (value == null) return '';
    return value
        .trim()
        .toUpperCase()
        .replaceAll('Á', 'A')
        .replaceAll('À', 'A')
        .replaceAll('Ã', 'A')
        .replaceAll('Â', 'A')
        .replaceAll('É', 'E')
        .replaceAll('Ê', 'E')
        .replaceAll('Í', 'I')
        .replaceAll('Ó', 'O')
        .replaceAll('Ô', 'O')
        .replaceAll('Õ', 'O')
        .replaceAll('Ú', 'U')
        .replaceAll('Ç', 'C');
  }

  /// Regra do aplicativo: somente `MEMBRO ATIVO` e `ESTAGIÁRIO` podem criar acesso e logar.
  static bool isAllowed(String? rawStatus) {
    final norm = _normalize(rawStatus);
    if (norm.isEmpty) return false;

    // Bloqueia explicitamente qualquer status com desistência, desligamento ou inatividade
    if (norm.contains('DESLIG') ||
        norm.contains('DESIST') ||
        norm.contains('INATIV') ||
        norm.contains('AFASTAD') ||
        norm.contains('EXCLU')) {
      return false;
    }

    if (norm == 'MEMBRO ATIVO' || norm == 'ATIVO') {
      return true;
    }

    if (norm.contains('ESTAGI')) {
      return true;
    }

    return false;
  }

  static String deniedMessage(String? currentStatus) {
    final clean = (currentStatus ?? '').trim();
    if (clean.isEmpty) {
      return 'Acesso permitido apenas para Membros Ativos e Estagiários. '
          'Seu status não consta como ativo no cadastro. Procure a secretaria.';
    }
    return 'Acesso permitido apenas para Membros Ativos e Estagiários '
        '(status atual: $clean). Em caso de dúvida, procure a secretaria.';
  }
}
