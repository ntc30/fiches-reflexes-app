import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../emergency_numbers.dart';
import '../stats_service.dart';
import '../theme.dart';

Future<void> openContactUri(BuildContext context, EmergencyContact contact) async {
  final uri = Uri.tryParse(contact.uri);
  if (uri == null) return;
  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: contact.isWeb ? '_blank' : '_self',
    );
    if (launched) return;
  } catch (_) {}
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Impossible d’ouvrir ${contact.label} (${contact.numberOrHost}).'),
    ),
  );
}

void showEmergencySheet(BuildContext context, {required ClicPalette palette}) {
  StatsService.recordEmergencyOpen();
  final p = palette;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: p.border),
    ),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.emergency, color: Color(0xFFFF5252), size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Numéros d’urgence & d’aide',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 20,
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
              const SizedBox(height: 4),
              Text(
                'Touchez un contact pour appeler ou ouvrir le service directement.',
                style: TextStyle(color: p.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: emergencyContacts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final contact = emergencyContacts[i];
                    return Material(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => openContactUri(ctx, contact),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: p.highContrast
                                  ? Colors.white70
                                  : contact.accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(children: [
                            CircleAvatar(
                              backgroundColor: contact.accent.withValues(alpha: 0.18),
                              foregroundColor: contact.accent,
                              child: Icon(contact.icon, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    contact.label,
                                    style: TextStyle(
                                      color: p.text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    contact.description,
                                    style: TextStyle(color: p.muted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: contact.accent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                contact.isWeb ? 'Ouvrir' : contact.numberOrHost,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
