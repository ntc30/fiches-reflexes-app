import 'package:fiches_reflexes/phone_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('linkifyPhones', () {
    test('links standard French phone numbers', () {
      expect(
        linkifyPhones('Appelez le 04 66 29 25 13.'),
        'Appelez le [04 66 29 25 13](tel:0466292513).',
      );
      expect(
        linkifyPhones('International: 0033 6 12 34 56 78'),
        'International: [0033 6 12 34 56 78](tel:+33612345678)',
      );
    });

    test('links short 3-digit and 4-digit prevention numbers', () {
      expect(linkifyPhones('Appelez le 3018'), 'Appelez le [3018](tel:3018)');
      expect(linkifyPhones('Aide 3114 et 3919'), 'Aide [3114](tel:3114) et [3919](tel:3919)');
      expect(linkifyPhones('Discriminations : 3928'), 'Discriminations : [3928](tel:3928)');
      expect(linkifyPhones('Urgence SMS : 114'), 'Urgence SMS : [114](tel:114)');
      expect(linkifyPhones('Enfance : 119'), 'Enfance : [119](tel:119)');
    });

    test('does not link postal codes or existing links', () {
      expect(linkifyPhones('30000 Nîmes'), '30000 Nîmes');
      expect(linkifyPhones('[3018](tel:3018)'), '[3018](tel:3018)');
      expect(linkifyPhones('`3018`'), '`3018`');
    });

    test('links contextual emergency numbers 15, 17, 18', () {
      expect(
        linkifyPhones('Appelez la Gendarmerie 17'),
        'Appelez la Gendarmerie [17](tel:17)',
      );
      expect(
        linkifyPhones('Enfant de 15 ans'),
        'Enfant de 15 ans',
      );
    });

    test('links raw email addresses', () {
      expect(
        linkifyPhones('Contact : csapa.nimes@addictions-france.org'),
        'Contact : [csapa.nimes@addictions-france.org](mailto:csapa.nimes@addictions-france.org)',
      );
    });

    test('ignores content inside fenced code blocks', () {
      const md = '```\n3018\ntest@example.org\n```';
      expect(linkifyPhones(md), md);
    });
  });
}
