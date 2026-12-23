import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/cpf_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/guide_entry.dart';
import '../../domain/entities/member_bundle.dart';
import '../../domain/entities/member_profile.dart';
import '../../domain/entities/spiritual_history.dart';

class MemberRemoteDataSource {
  MemberRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<MemberBundle> fetchCurrentMemberBundle() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final metadata = user.userMetadata ?? <String, dynamic>{};
    String? numeroCadastro = _nonEmpty(metadata['numero_cadastro']);
    final String? cadastroIdMeta = _nonEmpty(metadata['cadastro_id']);
    final String? cpfMeta = _nonEmpty(metadata['cpf']);
    final String? userEmail = _nonEmpty(user.email);

    // 1. Consulta tabela `profiles` (foto, medium_id, nome)
    Map<String, dynamic>? profileRow;
    try {
      profileRow = await _client
          .from('profiles')
          .select('id, name, role, medium_id, photo_url')
          .eq('id', user.id)
          .maybeSingle();
    } catch (_) {}

    // 2. Garante vínculo em `app_usuarios` no 1º login pós-confirmação de e-mail
    // e resolve o `numero_cadastro` via RPC `get_my_numero_cadastro` (Cláudia ou App)
    if (cpfMeta != null) {
      try {
        final linked = await _client.rpc(
          'vincular_usuario_app',
          params: {'p_cpf': CpfUtils.onlyDigits(cpfMeta)},
        );
        numeroCadastro ??= _nonEmpty(linked);
      } catch (_) {}
    }

    try {
      final myCad = await _client.rpc('get_my_numero_cadastro');
      final resolved = _nonEmpty(myCad);
      if (resolved != null) numeroCadastro = resolved;
    } catch (_) {}

    if (numeroCadastro == null) {
      try {
        final rpcRes = await _client.rpc('get_user_numero_cadastro');
        numeroCadastro = _nonEmpty(rpcRes);
      } catch (_) {}
    }
    if (numeroCadastro == null) {
      try {
        final appRow = await _client
            .from('app_usuarios')
            .select('numero_cadastro')
            .eq('user_id', user.id)
            .maybeSingle();
        numeroCadastro = _nonEmpty(appRow?['numero_cadastro']);
      } catch (_) {}
    }

    final cadVariants = _cadastroVariants(numeroCadastro);

    // 3. Tenta localizar na tabela `cadastro`
    Map<String, dynamic>? cadastroRow;
    try {
      if (cadastroIdMeta != null) {
        cadastroRow = await _client
            .from('cadastro')
            .select('*')
            .eq('id', cadastroIdMeta)
            .maybeSingle();
      }
      if (cadastroRow == null && cadVariants.isNotEmpty) {
        final orFilter = cadVariants.map((v) => 'CADASTRO.eq.$v').join(',');
        final rows = await _client
            .from('cadastro')
            .select('*')
            .or(orFilter)
            .limit(1);
        if (rows.isNotEmpty) cadastroRow = rows.first;
      }
      if (cadastroRow == null && cpfMeta != null) {
        final digits = CpfUtils.onlyDigits(cpfMeta);
        final formatted = CpfUtils.formatCpf(digits);
        final rows = await _client
            .from('cadastro')
            .select('*')
            .or('CPF.eq.$formatted,CPF.eq.$digits')
            .limit(1);
        if (rows.isNotEmpty) cadastroRow = rows.first;
      }
      if (cadastroRow == null && userEmail != null) {
        final rows = await _client
            .from('cadastro')
            .select('*')
            .ilike('E-MAIL', userEmail)
            .limit(1);
        if (rows.isNotEmpty) cadastroRow = rows.first;
      }
    } catch (_) {}

    // 4. Fallback em `usuarios_sistema` e `usuarios` para obter `numero_cadastro`
    Map<String, dynamic>? usuarioRow;
    try {
      if (numeroCadastro == null && cadastroRow != null) {
        numeroCadastro = _nonEmpty(cadastroRow['CADASTRO']);
      }
      if (numeroCadastro == null && userEmail != null) {
        final sysRows = await _client
            .from('usuarios_sistema')
            .select('numero_cadastro')
            .ilike('email', userEmail)
            .eq('ativo', true)
            .limit(1);
        if (sysRows.isNotEmpty) {
          numeroCadastro = _nonEmpty(sysRows.first['numero_cadastro']);
        }
      }
      if (numeroCadastro != null) {
        final rows = await _client
            .from('usuarios')
            .select('*')
            .eq('numero_cadastro', numeroCadastro)
            .limit(1);
        if (rows.isNotEmpty) usuarioRow = rows.first;
      } else if (userEmail != null) {
        final rows = await _client
            .from('usuarios')
            .select('*')
            .ilike('email', userEmail)
            .limit(1);
        if (rows.isNotEmpty) {
          usuarioRow = rows.first;
          numeroCadastro = _nonEmpty(usuarioRow['numero_cadastro']);
        }
      }
      // Se achou numero_cadastro depois, recarrega cadastroRow se ainda nulo
      if (cadastroRow == null && numeroCadastro != null) {
        final rows = await _client
            .from('cadastro')
            .select('*')
            .eq('CADASTRO', numeroCadastro)
            .limit(1);
        if (rows.isNotEmpty) cadastroRow = rows.first;
      }
    } catch (_) {}

    final resolvedCadastro =
        numeroCadastro ?? _nonEmpty(cadastroRow?['CADASTRO']) ?? '';
    final resolvedNome = _nonEmpty(cadastroRow?['NOME']) ??
        _nonEmpty(usuarioRow?['nome']) ??
        _nonEmpty(profileRow?['name']) ??
        _nonEmpty(metadata['nome']) ??
        'Médium';

    // 5. Busca `membros_historico` (aceita nº exato ou normalizado sem zeros à esquerda)
    Map<String, dynamic>? historicoRow;
    final resolvedVariants = _cadastroVariants(resolvedCadastro);
    try {
      if (resolvedVariants.isNotEmpty) {
        final orFilter =
            resolvedVariants.map((v) => 'cadastro.eq.$v').join(',');
        final rows = await _client
            .from('membros_historico')
            .select('*')
            .or(orFilter)
            .order('updated_at', ascending: false)
            .limit(1);
        if (rows.isNotEmpty) historicoRow = rows.first;
      }
      if (historicoRow == null && resolvedNome != 'Médium') {
        final rows = await _client
            .from('membros_historico')
            .select('*')
            .ilike('nome', resolvedNome)
            .order('updated_at', ascending: false)
            .limit(1);
        if (rows.isNotEmpty) historicoRow = rows.first;
      }
    } catch (_) {}

    // 6. Busca complementar em `batismos`, `jogos_orixa`, `dados_mediunicos`, grupos
    Map<String, dynamic>? batismoRow;
    Map<String, dynamic>? jogoOrixaRow;
    Map<String, dynamic>? dadosMediunicosRow;
    final gruposTrabalhoExtras = <String>[];
    final gruposSocialExtras = <String>[];
    final gruposTarefaExtras = <String>[];

    if (resolvedVariants.isNotEmpty) {
      try {
        final rows = await _client
            .from('batismos')
            .select('*')
            .inFilter('numero_cadastro', resolvedVariants)
            .order('data_batismo', ascending: false)
            .limit(1);
        if (rows.isNotEmpty) batismoRow = rows.first;
      } catch (_) {}

      try {
        final rows = await _client
            .from('jogos_orixa')
            .select('*')
            .inFilter('numero_cadastro', resolvedVariants)
            .order('data_jogo', ascending: false)
            .limit(1);
        if (rows.isNotEmpty) jogoOrixaRow = rows.first;
      } catch (_) {}

      try {
        final rows = await _client
            .from('dados_mediunicos')
            .select('*')
            .inFilter('membro_id', resolvedVariants)
            .limit(1);
        if (rows.isNotEmpty) dadosMediunicosRow = rows.first;
      } catch (_) {}

      try {
        final rows = await _client
            .from('grupos_trabalhos_espirituais')
            .select('grupo_trabalho, atividade_espiritual')
            .inFilter('numero_cadastro', resolvedVariants);
        for (final r in rows) {
          final g = _nonEmpty(r['grupo_trabalho']) ??
              _nonEmpty(r['atividade_espiritual']);
          if (g != null) gruposTrabalhoExtras.add(g);
        }
      } catch (_) {}

      try {
        final rows = await _client
            .from('grupos_acoes_sociais')
            .select('grupo_acao_social')
            .inFilter('numero_cadastro', resolvedVariants);
        for (final r in rows) {
          final g = _nonEmpty(r['grupo_acao_social']);
          if (g != null) gruposSocialExtras.add(g);
        }
      } catch (_) {}

      try {
        final rows = await _client
            .from('grupos_tarefas')
            .select('grupo_tarefa')
            .inFilter('numero_cadastro', resolvedVariants);
        for (final r in rows) {
          final g = _nonEmpty(r['grupo_tarefa']);
          if (g != null) gruposTarefaExtras.add(g);
        }
      } catch (_) {}
    }

    // 7. Consulta opcional em `mediums` + `guides` + `phalanxes` (se autenticado e autorizado)
    String? mediumId = _nonEmpty(profileRow?['medium_id']);
    String? mediumRibbon;
    try {
      if (mediumId != null) {
        final mRow = await _client
            .from('mediums')
            .select('id, ribbon, degree')
            .eq('id', mediumId)
            .maybeSingle();
        mediumRibbon = _nonEmpty(mRow?['ribbon']) ?? _nonEmpty(mRow?['degree']);
      } else if (resolvedNome != 'Médium') {
        final mRows = await _client
            .from('mediums')
            .select('id, ribbon, degree')
            .ilike('name', resolvedNome)
            .limit(1);
        if (mRows.isNotEmpty) {
          mediumId = _nonEmpty(mRows.first['id']);
          mediumRibbon = _nonEmpty(mRows.first['ribbon']) ??
              _nonEmpty(mRows.first['degree']);
        }
      }
    } catch (_) {}

    // Monta MemberProfile
    final profile = MemberProfile(
      cadastroRowId: _nonEmpty(cadastroRow?['id']),
      numeroCadastro: resolvedCadastro,
      nome: resolvedNome,
      cpf: _nonEmpty(cadastroRow?['CPF']) ??
          _nonEmpty(usuarioRow?['cpf']) ??
          cpfMeta,
      email: _nonEmpty(cadastroRow?['E-MAIL']) ??
          _nonEmpty(usuarioRow?['email']) ??
          userEmail,
      dataNascimento: AppDateUtils.parseFlexibleDate(
        cadastroRow?['nascimento'] ??
            cadastroRow?['NASCIMENTO'] ??
            usuarioRow?['data_nascimento'],
      ),
      telefone: _nonEmpty(cadastroRow?['TELEFONE']) ??
          _nonEmpty(usuarioRow?['telefone_fixo']),
      celular: _nonEmpty(cadastroRow?['CELULAR']) ??
          _nonEmpty(usuarioRow?['telefone_celular']),
      rua: _nonEmpty(cadastroRow?['RUA']),
      numero: _nonEmpty(cadastroRow?['NUMERO']),
      complemento: _nonEmpty(cadastroRow?['COMPLEMENTO']),
      bairro: _nonEmpty(cadastroRow?['BAIRRO']),
      cep: _nonEmpty(cadastroRow?['CEP']),
      cidade: _nonEmpty(cadastroRow?['CIDADE']),
      estado: _nonEmpty(cadastroRow?['UF']),
      nucleo: _nonEmpty(historicoRow?['nucleo']) ??
          _nonEmpty(cadastroRow?['NUCLEO']) ??
          _nonEmpty(usuarioRow?['nucleo_pertence']),
      photoUrl: _nonEmpty(profileRow?['photo_url']) ??
          _nonEmpty(metadata['photo_url']),
    );

    // Outros Orixás combinando `terceiro_quarto_orixa` ou `terceiro_orixa`/`quarto_orixa`
    final outrosParts = <String>[
      if (_nonEmpty(historicoRow?['terceiro_quarto_orixa']) != null)
        _nonEmpty(historicoRow?['terceiro_quarto_orixa'])!,
      if (_nonEmpty(historicoRow?['terceiro_quarto_orixa']) == null &&
          (_nonEmpty(historicoRow?['terceiro_orixa']) ??
                  _nonEmpty(usuarioRow?['terceiro_orixa'])) !=
              null)
        (_nonEmpty(historicoRow?['terceiro_orixa']) ??
            _nonEmpty(usuarioRow?['terceiro_orixa']))!,
      if (_nonEmpty(historicoRow?['terceiro_quarto_orixa']) == null &&
          (_nonEmpty(historicoRow?['quarto_orixa']) ??
                  _nonEmpty(usuarioRow?['quarto_orixa'])) !=
              null)
        (_nonEmpty(historicoRow?['quarto_orixa']) ??
            _nonEmpty(usuarioRow?['quarto_orixa']))!,
    ];

    final grauFita = _nonEmpty(historicoRow?['classificacao']) ??
        mediumRibbon ??
        _nonEmpty(dadosMediunicosRow?['grau']) ??
        _nonEmpty(usuarioRow?['classificacao']);

    final history = SpiritualHistory(
      historicoRowId: _nonEmpty(historicoRow?['id']),
      dataEntrada: AppDateUtils.parseFlexibleDate(
        cadastroRow?['data_cadastro'] ??
            cadastroRow?['DATA_CADASTRO'] ??
            historicoRow?['inicio_estagio'] ??
            historicoRow?['inicio_primeiro_estagio'] ??
            usuarioRow?['data_cadastro'],
      ),
      dataBatismo: AppDateUtils.parseFlexibleDate(
        historicoRow?['ritual_batismo'] ??
            historicoRow?['data_batizado'] ??
            batismoRow?['data_batismo'] ??
            cadastroRow?['data_batismo'] ??
            cadastroRow?['DATA_BATISMO'] ??
            usuarioRow?['data_batismo'],
      ),
      madrinha: _nonEmpty(historicoRow?['madrinha_batismo']) ??
          _nonEmpty(batismoRow?['madrinha_nome']) ??
          _nonEmpty(cadastroRow?['MADRINHA']) ??
          _nonEmpty(usuarioRow?['madrinha_batismo']),
      padrinho: _nonEmpty(historicoRow?['padrinho_batismo']) ??
          _nonEmpty(batismoRow?['padrinho_nome']) ??
          _nonEmpty(cadastroRow?['PADRINHO']) ??
          _nonEmpty(usuarioRow?['padrinho_batismo']),
      primeiroOrixa: _nonEmpty(historicoRow?['primeiro_orixa']) ??
          _nonEmpty(jogoOrixaRow?['orixa_principal']) ??
          _nonEmpty(usuarioRow?['primeiro_orixa']),
      adjuntoPrimeiroOrixa: _nonEmpty(historicoRow?['adjunto_primeiro_orixa']) ??
          _nonEmpty(usuarioRow?['adjunto_primeiro_orixa']),
      segundoOrixa: _nonEmpty(historicoRow?['segundo_orixa']) ??
          _nonEmpty(jogoOrixaRow?['orixa_junto']) ??
          _nonEmpty(usuarioRow?['segundo_orixa']),
      adjuntoSegundoOrixa: _nonEmpty(historicoRow?['adjunto_segundo_orixa']) ??
          _nonEmpty(usuarioRow?['adjunto_segundo_orixa']),
      outrosOrixas: outrosParts.isEmpty ? null : outrosParts.join(' / '),
      dataJogoOrixa: AppDateUtils.parseFlexibleDate(
        historicoRow?['jogo_orixa'] ??
            historicoRow?['data_jogo_orixa'] ??
            jogoOrixaRow?['data_jogo'] ??
            usuarioRow?['data_jogo_orixa'],
      ),
      grauFita: grauFita,
      diaDesenvolvimento: _nonEmpty(historicoRow?['dia_sessao']) ??
          _nonEmpty(usuarioRow?['dia_sessao']),
      grupoTrabalhoEspiritual:
          _nonEmpty(historicoRow?['grupo_trabalho_espiritual']) ??
              _nonEmpty(usuarioRow?['grupo_atividade_espiritual']),
      acaoSocial: _nonEmpty(historicoRow?['acao_social']) ??
          _nonEmpty(usuarioRow?['grupo_acao_social']),
      grupoTarefa: _nonEmpty(historicoRow?['grupo_tarefa']) ??
          _nonEmpty(usuarioRow?['grupo_tarefa']),
      nucleo: profile.nucleo,
      funcao: _nonEmpty(historicoRow?['funcao']) ??
          _nonEmpty(dadosMediunicosRow?['funcao']),
      status: _nonEmpty(historicoRow?['status']) ??
          _nonEmpty(usuarioRow?['status_atual']),
      atividadeEspiritual: _nonEmpty(historicoRow?['atividade_espiritual']) ??
          _nonEmpty(usuarioRow?['atividade_espiritual']),
      cargoLideranca: _nonEmpty(historicoRow?['cargo_lideranca']) ??
          _nonEmpty(usuarioRow?['cargo_lideranca']),
      dataCoroacao: AppDateUtils.parseFlexibleDate(
        historicoRow?['coroacao_sacerdote'] ??
            historicoRow?['data_coroacao_sacerdote'] ??
            usuarioRow?['coroacao_sacerdote'],
      ),
      gruposExtrasTrabalho: gruposTrabalhoExtras,
      gruposExtrasSocial: gruposSocialExtras,
      gruposExtrasTarefa: gruposTarefaExtras,
    );

    // Monta lista das 7 Falanges de Guias a partir de `membros_historico` + `dados_mediunicos`
    final guides = <GuideEntry>[
      GuideEntry(
        columnKey: 'nome_pv',
        falangeName: 'Pretos Velhos',
        guideName: _pickGuide(historicoRow, dadosMediunicosRow, 'nome_pv'),
        accentColor: AppColors.rainbowLilac,
        icon: Icons.self_improvement_rounded,
      ),
      GuideEntry(
        columnKey: 'nome_cab',
        falangeName: 'Caboclos',
        guideName: _pickGuide(historicoRow, dadosMediunicosRow, 'nome_cab'),
        accentColor: AppColors.rainbowGreen,
        icon: Icons.forest_rounded,
      ),
      GuideEntry(
        columnKey: 'nome_bai',
        falangeName: 'Baianos',
        guideName: _pickGuide(historicoRow, dadosMediunicosRow, 'nome_bai'),
        accentColor: AppColors.rainbowYellow,
        icon: Icons.wb_sunny_rounded,
      ),
      GuideEntry(
        columnKey: 'nome_mar',
        falangeName: 'Marinheiros',
        guideName: _pickGuide(historicoRow, dadosMediunicosRow, 'nome_mar'),
        accentColor: AppColors.rainbowBlue,
        icon: Icons.sailing_rounded,
      ),
      GuideEntry(
        columnKey: 'nome_mal',
        falangeName: 'Malandros',
        guideName: _pickGuide(historicoRow, dadosMediunicosRow, 'nome_mal'),
        accentColor: AppColors.rainbowCoral,
        icon: Icons.music_note_rounded,
      ),
      GuideEntry(
        columnKey: 'nome_cig',
        falangeName: 'Ciganos',
        guideName: _pickGuide(historicoRow, dadosMediunicosRow, 'nome_cig'),
        accentColor: AppColors.rainbowIndigo,
        icon: Icons.auto_awesome_rounded,
      ),
      GuideEntry(
        columnKey: 'nome_pr',
        falangeName: 'Povo da Rua',
        guideName: _pickGuide(historicoRow, dadosMediunicosRow, 'nome_pr'),
        accentColor: AppColors.rainbowRed,
        icon: Icons.local_fire_department_rounded,
      ),
    ];

    // Se o médium também tiver registros extras na tabela `guides` + `phalanxes`, mescla
    if (mediumId != null) {
      try {
        final rows = await _client
            .from('guides')
            .select('id, name, phalanx_id, phalanxes(name)')
            .eq('medium_id', mediumId);
        for (final row in rows) {
          final gName = _nonEmpty(row['name']);
          final phalanxObj = row['phalanxes'];
          final phalanxName = phalanxObj is Map
              ? _nonEmpty(phalanxObj['name'])
              : null;
          if (phalanxName == null) continue;
          final existingIndex = guides.indexWhere(
            (g) => g.falangeName.toLowerCase() == phalanxName.toLowerCase(),
          );
          if (existingIndex >= 0) {
            final current = guides[existingIndex];
            guides[existingIndex] = GuideEntry(
              columnKey: current.columnKey,
              falangeName: current.falangeName,
              guideName: current.guideName.isNotEmpty
                  ? current.guideName
                  : (gName ?? ''),
              accentColor: current.accentColor,
              icon: current.icon,
              guideTableId: _nonEmpty(row['id']),
              phalanxId: _nonEmpty(row['phalanx_id']),
            );
          } else {
            guides.add(
              GuideEntry(
                columnKey: 'custom',
                falangeName: phalanxName,
                guideName: gName ?? '',
                accentColor: AppColors.rainbowBlue,
                icon: Icons.stars_rounded,
                guideTableId: _nonEmpty(row['id']),
                phalanxId: _nonEmpty(row['phalanx_id']),
              ),
            );
          }
        }
      } catch (_) {}
    }

    return MemberBundle(
      profile: profile,
      history: history,
      guides: guides,
      mediumId: mediumId,
    );
  }

  Future<MemberProfile> updatePersonalProfile(MemberProfile updated) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final payload = <String, dynamic>{
      'NOME': updated.nome.trim(),
      'E-MAIL': updated.email?.trim(),
      'TELEFONE': updated.telefone?.trim(),
      'CELULAR': updated.celular?.trim(),
      'RUA': updated.rua?.trim(),
      'NUMERO': updated.numero?.trim(),
      'COMPLEMENTO': updated.complemento?.trim(),
      'BAIRRO': updated.bairro?.trim(),
      'CEP': updated.cep?.trim(),
      'CIDADE': updated.cidade?.trim(),
      'UF': updated.estado?.trim().toUpperCase(),
      if (updated.dataNascimento != null) ...{
        'nascimento': AppDateUtils.formatDateIso(updated.dataNascimento!),
        'NASCIMENTO': AppDateUtils.formatDateIso(updated.dataNascimento!),
      },
    };

    List<dynamic> updatedRows = const [];
    if ((updated.cadastroRowId ?? '').isNotEmpty) {
      updatedRows = await _client
          .from('cadastro')
          .update(payload)
          .eq('id', updated.cadastroRowId!)
          .select('id');
    } else if (updated.numeroCadastro.isNotEmpty) {
      updatedRows = await _client
          .from('cadastro')
          .update(payload)
          .inFilter('CADASTRO', _cadastroVariants(updated.numeroCadastro))
          .select('id');
    } else {
      throw Exception('Cadastro não localizado para atualização.');
    }

    if (updatedRows.isEmpty) {
      throw Exception(
        'Não foi possível salvar os dados pessoais (permissão UPDATE em cadastro não liberada no Supabase).',
      );
    }

    // Best-effort sincroniza `usuarios` e `profiles`
    if (updated.numeroCadastro.isNotEmpty) {
      try {
        await _client.from('usuarios').update({
          'nome': updated.nome.trim(),
          'email': updated.email?.trim(),
          'telefone_fixo': updated.telefone?.trim(),
          'telefone_celular': updated.celular?.trim(),
          if (updated.dataNascimento != null)
            'data_nascimento': AppDateUtils.formatDateIso(
              updated.dataNascimento!,
            ),
          'endereco': updated.formattedAddress,
        }).eq('numero_cadastro', updated.numeroCadastro);
      } catch (_) {}
    }

    try {
      await _client.auth.updateUser(
        UserAttributes(data: {'nome': updated.nome.trim()}),
      );
    } catch (_) {}

    return updated;
  }

  Future<String> uploadProfilePhoto({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    final ext = fileExtension.replaceAll('.', '').toLowerCase();
    final path = '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';

    try {
      await _client.storage.from('avatars').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
            ),
          );
      final publicUrl = _client.storage.from('avatars').getPublicUrl(path);

      // Salva URL da foto nos metadados da conta (funciona para contas Cláudia e App
      // sem alterar `profiles`, que pertence ao sistema de consultas)
      await _client.auth.updateUser(
        UserAttributes(data: {'photo_url': publicUrl}),
      );
      return publicUrl;
    } on StorageException catch (e) {
      throw Exception(
        'Não foi possível enviar a foto (verifique o bucket "avatars" no Supabase Storage): ${e.message}',
      );
    }
  }

  Future<void> updateGuideName({
    required MemberBundle bundle,
    required GuideEntry guide,
    required String newGuideName,
  }) async {
    final cleanName = newGuideName.trim();
    var updatedAny = false;

    // 1. Tenta primeiro via RPC dedicada `atualizar_guia_proprio` (segura e imune a bloqueios RLS)
    if (guide.columnKey != 'custom') {
      try {
        final rpcRes = await _client.rpc(
          'atualizar_guia_proprio',
          params: {
            'p_coluna': guide.columnKey,
            'p_nome_guia': cleanName,
          },
        );
        if (rpcRes == true) {
          updatedAny = true;
        }
      } catch (_) {}

      // 2. Fallback: UPDATE direto em `membros_historico` validando se alguma linha foi realmente alterada
      if (!updatedAny) {
        final variants = _cadastroVariants(bundle.profile.numeroCadastro);
        List<dynamic> updatedRows = const [];

        if ((bundle.history.historicoRowId ?? '').isNotEmpty) {
          updatedRows = await _client
              .from('membros_historico')
              .update({guide.columnKey: cleanName})
              .eq('id', bundle.history.historicoRowId!)
              .select('id');
        }

        if (updatedRows.isEmpty && variants.isNotEmpty) {
          updatedRows = await _client
              .from('membros_historico')
              .update({guide.columnKey: cleanName})
              .inFilter('cadastro', variants)
              .select('id');
        }

        if (updatedRows.isNotEmpty) {
          updatedAny = true;
        }

        // Sincroniza em `dados_mediunicos` se existir registro
        if (variants.isNotEmpty) {
          try {
            await _client
                .from('dados_mediunicos')
                .update({guide.columnKey: cleanName})
                .inFilter('membro_id', variants);
          } catch (_) {}
        }
      }
    }

    // 3. Atualiza em `guides` se vinculado
    if ((guide.guideTableId ?? '').isNotEmpty) {
      final rows = await _client
          .from('guides')
          .update({'name': cleanName})
          .eq('id', guide.guideTableId!)
          .select('id');
      if (rows.isNotEmpty) {
        updatedAny = true;
      }
    }

    if (!updatedAny) {
      throw Exception(
        'Não foi possível gravar o nome do guia em membros_historico. '
        'Verifique se a política UPDATE / RPC atualizar_guia_proprio foi aplicada no Supabase.',
      );
    }
  }

  String _pickGuide(
    Map<String, dynamic>? historicoRow,
    Map<String, dynamic>? dadosMediunicosRow,
    String key,
  ) {
    return _nonEmpty(historicoRow?[key]) ??
        _nonEmpty(dadosMediunicosRow?[key]) ??
        '';
  }

  List<String> _cadastroVariants(String? raw) {
    final clean = _nonEmpty(raw);
    if (clean == null) return const [];
    final digits = CpfUtils.onlyDigits(clean);
    final trimmed = digits.replaceFirst(RegExp(r'^0+'), '');
    final set = <String>{
      clean,
      if (digits.isNotEmpty) digits,
      if (trimmed.isNotEmpty) trimmed,
      if (trimmed.isNotEmpty && trimmed.length < 5) trimmed.padLeft(5, '0'),
    };
    return set.toList();
  }

  String? _nonEmpty(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    if (str.isEmpty || str.toLowerCase() == 'null') return null;
    return str;
  }
}
