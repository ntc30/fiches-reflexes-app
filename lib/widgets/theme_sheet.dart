import 'package:flutter/material.dart';
import '../prefs.dart';
import '../pwa_install.dart';
import '../theme.dart';
import 'install_sheet.dart';

void showThemeSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ValueListenableBuilder<int>(
      valueListenable: Prefs.revision,
      builder: (_, __, ___) {
        final p = Prefs.palette;
        final currentStyle = Prefs.themeStyle.value;
        final winter = Prefs.winterMode.value;
        final hc = Prefs.contrast.value;

        Widget styleOption({
          required AppThemeStyle style,
          required String title,
          required String subtitle,
          required IconData icon,
          required Color previewBg,
          required Color previewAccent,
        }) {
          final selected = !hc && currentStyle == style;
          return Expanded(
            child: Material(
              color: selected
                  ? p.accent.withValues(alpha: p.isDark ? 0.20 : 0.12)
                  : p.surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Prefs.setContrast(false);
                  Prefs.setThemeStyle(style);
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? p.accent : p.border,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: previewBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: previewAccent, width: 2),
                          ),
                          child: Icon(icon, size: 17, color: previewAccent),
                        ),
                        const Spacer(),
                        if (selected)
                          Icon(Icons.check_circle, color: p.accent, size: 20),
                      ]),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: TextStyle(
                          color: p.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(color: p.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: p.border),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.palette_outlined, color: p.accent, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Apparence & lecture',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fermer',
                      icon: Icon(Icons.close, color: p.muted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    styleOption(
                      style: AppThemeStyle.light,
                      title: 'Clair',
                      subtitle: 'Accessible & lisible',
                      icon: Icons.light_mode,
                      previewBg: const Color(0xFFF4F7FB),
                      previewAccent: const Color(0xFF0B3B8C),
                    ),
                    const SizedBox(width: 12),
                    styleOption(
                      style: AppThemeStyle.dark,
                      title: 'Sombre',
                      subtitle: 'Discret & apaisant',
                      icon: Icons.dark_mode,
                      previewBg: const Color(0xFF0E1B2A),
                      previewAccent: const Color(0xFF2DD4BF),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    activeThumbColor: p.accent,
                    secondary: Icon(
                      Icons.ac_unit,
                      color: winter && !hc ? const Color(0xFF60A5FA) : p.muted,
                    ),
                    title: Text(
                      'Thème hiver (neige légère)',
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Teinte givrée et flocons discrets',
                      style: TextStyle(color: p.muted, fontSize: 12),
                    ),
                    value: winter,
                    onChanged: hc ? null : Prefs.setWinterMode,
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    activeThumbColor: p.accent,
                    secondary: Icon(Icons.contrast, color: p.muted),
                    title: Text(
                      'Contraste élevé',
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Fond noir pur & texte renforcé',
                      style: TextStyle(color: p.muted, fontSize: 12),
                    ),
                    value: hc,
                    onChanged: Prefs.setContrast,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Taille du texte',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  ValueListenableBuilder<double>(
                    valueListenable: Prefs.textScale,
                    builder: (_, v, __) => Slider(
                      value: v,
                      min: 0.8,
                      max: 1.8,
                      divisions: 10,
                      label: '${(v * 100).round()} %',
                      activeColor: p.accent,
                      onChanged: Prefs.setScale,
                    ),
                  ),
                  if (isPwaInstallAvailable()) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          showInstallSheet(context, palette: p);
                        },
                        icon: const Icon(Icons.install_mobile),
                        label: const Text('Installer Clic30 (iPhone & Android)'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
