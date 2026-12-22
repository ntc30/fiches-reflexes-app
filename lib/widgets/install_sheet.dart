import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../pwa_install.dart';
import '../theme.dart';

const latestApkDownloadUrl =
    'https://github.com/ntc30/fiches-reflexes-app/releases/latest/download/fiches-reflexes.apk';

void showInstallSheet(BuildContext context, {required ClicPalette palette}) {
  final p = palette;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: p.surface,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      side: BorderSide(color: p.border),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(Icons.install_mobile, color: p.accent, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Installer Clic30 sur téléphone',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 18,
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
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: p.border),
              ),
              tileColor: p.surfaceAlt,
              leading: Icon(Icons.phonelink_setup, color: p.accent),
              title: Text(
                'Version Web (iPhone & Android)',
                style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Ajoute l’icône Clic30 sur votre écran d’accueil sans store.',
                style: TextStyle(color: p.muted, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(ctx);
                triggerPwaInstall();
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: p.border),
              ),
              tileColor: p.surfaceAlt,
              leading: const Icon(Icons.android, color: Color(0xFF16A34A)),
              title: Text(
                'Application Android (APK)',
                style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Télécharge la dernière version installable (.apk).',
                style: TextStyle(color: p.muted, fontSize: 12),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(latestApkDownloadUrl);
                try {
                  await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                    webOnlyWindowName: '_blank',
                  );
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Impossible d’ouvrir le téléchargement APK.'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}
