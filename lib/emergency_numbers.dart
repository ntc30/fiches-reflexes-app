import 'package:flutter/material.dart';

class EmergencyContact {
  final String label;
  final String numberOrHost;
  final String description;
  final String uri;
  final IconData icon;
  final Color accent;
  final bool isWeb;

  const EmergencyContact({
    required this.label,
    required this.numberOrHost,
    required this.description,
    required this.uri,
    required this.icon,
    required this.accent,
    this.isWeb = false,
  });
}

const emergencyContacts = <EmergencyContact>[
  EmergencyContact(
    label: 'Police / Gendarmerie',
    numberOrHost: '17',
    description: 'Urgence immédiate — 24h/24 et 7j/7',
    uri: 'tel:17',
    icon: Icons.local_police,
    accent: Color(0xFFFF5252),
  ),
  EmergencyContact(
    label: 'Urgence par SMS',
    numberOrHost: '114',
    description: 'Personnes sourdes ou en danger immédiat',
    uri: 'tel:114',
    icon: Icons.sms,
    accent: Color(0xFFFF7043),
  ),
  EmergencyContact(
    label: 'Allo Enfance en Danger',
    numberOrHost: '119',
    description: 'Gratuit et confidentiel — 24h/24 et 7j/7',
    uri: 'tel:119',
    icon: Icons.child_care,
    accent: Color(0xFFFFB74D),
  ),
  EmergencyContact(
    label: 'Harcèlement & cyberharcèlement',
    numberOrHost: '3018',
    description: 'Gratuit et anonyme — 7j/7 de 9 h à 23 h',
    uri: 'tel:3018',
    icon: Icons.shield,
    accent: Color(0xFF4DA3FF),
  ),
  EmergencyContact(
    label: 'Prévention du suicide',
    numberOrHost: '3114',
    description: 'Gratuit — 24h/24 et 7j/7',
    uri: 'tel:3114',
    icon: Icons.support_agent,
    accent: Color(0xFF81C784),
  ),
  EmergencyContact(
    label: 'Violence Femmes Info',
    numberOrHost: '3919',
    description: 'Écoute anonyme et gratuite',
    uri: 'tel:3919',
    icon: Icons.hearing,
    accent: Color(0xFFBA68C8),
  ),
  EmergencyContact(
    label: 'Discriminations',
    numberOrHost: '3928',
    description: 'Information et accompagnement',
    uri: 'tel:3928',
    icon: Icons.balance,
    accent: Color(0xFF4DD0E1),
  ),
  EmergencyContact(
    label: 'Ma Sécurité',
    numberOrHost: 'masecurite.interieur.gouv.fr',
    description: 'Échange en ligne avec un policier ou un gendarme',
    uri: 'https://www.masecurite.interieur.gouv.fr/',
    icon: Icons.forum,
    accent: Color(0xFF64B5F6),
    isWeb: true,
  ),
];
