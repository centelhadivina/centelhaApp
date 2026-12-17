import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/house_info.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/centelha_logo.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/rainbow_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/theme_toggle_button.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Future<void> _openUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.parse(rawUrl);
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir o link neste dispositivo.'),
        ),
      );
    }
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final encoded = Uri.encodeComponent(HouseInfo.whatsappDefaultMessage);
    final url = 'https://wa.me/${HouseInfo.whatsappNumber}?text=$encoded';
    await _openUrl(context, url);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Ajuda e Contatos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 6),
        ],
      ),
      body: AuroraBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
            children: [
              // Institutional Hero + WhatsApp CTA
              GlassCard(
                showRainbowTopBar: true,
                accentColor: AppColors.rainbowGreen,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const CentelhaLogo(size: 52, showHalo: true),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                HouseInfo.houseName,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary,
                                ),
                              ),
                              Text(
                                HouseInfo.houseTagline,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    RainbowButton(
                      label: 'Fale Conosco no WhatsApp',
                      icon: Icons.chat_rounded,
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF1E9E54),
                          AppColors.whatsapp,
                          AppColors.rainbowGreen,
                        ],
                      ),
                      onPressed: () => _openWhatsApp(context),
                    ),
                    const SizedBox(height: 10),
                    GlassOutlineButton(
                      label: 'Visitar Site • ${HouseInfo.websiteDisplay}',
                      icon: Icons.language_rounded,
                      accentColor: AppColors.rainbowBlue,
                      onPressed: () => _openUrl(context, HouseInfo.websiteUrl),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              const SectionHeader(
                title: 'Informações Institucionais',
                subtitle: 'Setores e contatos da Centelha Divina',
                accentColor: AppColors.rainbowYellow,
              ),
              const SizedBox(height: 12),

              const _HelpSectionCard(
                info: HouseInfo.houseData,
                icon: Icons.location_on_outlined,
                accent: AppColors.rainbowRed,
              ),
              const SizedBox(height: 12),
              const _HelpSectionCard(
                info: HouseInfo.secretariat,
                icon: Icons.support_agent_rounded,
                accent: AppColors.rainbowCoral,
              ),
              const SizedBox(height: 12),
              const _HelpSectionCard(
                info: HouseInfo.finance,
                icon: Icons.account_balance_wallet_outlined,
                accent: AppColors.rainbowYellow,
              ),
              const SizedBox(height: 12),
              const _HelpSectionCard(
                info: HouseInfo.president,
                icon: Icons.workspace_premium_outlined,
                accent: AppColors.rainbowBlue,
              ),
              const SizedBox(height: 12),
              const _HelpSectionCard(
                info: HouseInfo.vicePresident,
                icon: Icons.stars_outlined,
                accent: AppColors.rainbowLilac,
              ),
              const SizedBox(height: 16),

              // Site direct card
              GlassCard(
                onTap: () => _openUrl(context, HouseInfo.websiteUrl),
                accentColor: AppColors.rainbowIndigo,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.public_rounded,
                      color: p.readableAccent(AppColors.rainbowIndigo),
                      size: 24,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Site Oficial da Centelha',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            HouseInfo.websiteUrl,
                            style: TextStyle(
                              fontSize: 13,
                              color: p.readableAccent(AppColors.rainbowBlue),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.open_in_new_rounded,
                      color: p.textMuted,
                      size: 19,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpSectionCard extends StatelessWidget {
  const _HelpSectionCard({
    required this.info,
    required this.icon,
    required this.accent,
  });

  final ContactSectionInfo info;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readable = p.readableAccent(accent);

    return GlassCard(
      accentColor: accent,
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: accent.withValues(alpha: p.isDark ? 0.16 : 0.13),
                ),
                child: Icon(icon, color: readable, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      info.subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: readable,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            info.details,
            style: TextStyle(
              fontSize: 13.5,
              color: p.textSecondary,
              height: 1.42,
            ),
          ),
          if (info.phone != null || info.email != null || info.schedule != null) ...[
            const SizedBox(height: 10),
            if (info.phone != null)
              _ContactLine(
                icon: Icons.phone_outlined,
                text: info.phone!,
              ),
            if (info.email != null)
              _ContactLine(
                icon: Icons.mail_outline_rounded,
                text: info.email!,
              ),
            if (info.schedule != null)
              _ContactLine(
                icon: Icons.schedule_rounded,
                text: info.schedule!,
              ),
          ],
        ],
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: p.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                color: p.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
