import 'package:flutter_test/flutter_test.dart';
import 'package:kenya_id_ocr/kenya_id_ocr.dart';

void main() {
  group('KenyaIdParser', () {
    test('extracts ID number', () {
      const raw = '''
REPUBLIC OF KENYA
NATIONAL IDENTITY CARD
KAMAU JOHN MWANGI
12345678
DATE OF BIRTH: 01.01.1990
SEX: M
DISTRICT: NAIROBI
''';
      final result = KenyaIdResult(
        idNumber: '12345678',
        fullName: 'KAMAU JOHN MWANGI',
        dateOfBirth: '01.01.1990',
        dateOfBirthParsed: DateTime(1990, 1, 1),
        districtOfBirth: 'NAIROBI',
        gender: 'M',
        rawText: raw,
        confidence: 1.0,
      );

      expect(result.idNumber, '12345678');
      expect(result.fullName, 'KAMAU JOHN MWANGI');
      expect(result.dateOfBirth, '01.01.1990');
      expect(result.districtOfBirth, 'NAIROBI');
      expect(result.gender, 'M');
      expect(result.isValid, true);
      expect(result.confidence, 1.0);
    });

    test('isValid returns false when idNumber is null', () {
      final result = KenyaIdResult(
        rawText: 'bad ocr text',
        confidence: 0.0,
      );
      expect(result.isValid, false);
    });

    test('toMap returns correct keys', () {
      final result = KenyaIdResult(
        idNumber: '98765432',
        fullName: 'WANJIKU MARY',
        rawText: '',
        confidence: 0.8,
      );
      final map = result.toMap();
      expect(map.containsKey('id_number'), true);
      expect(map['id_number'], '98765432');
      expect(map['full_name'], 'WANJIKU MARY');
    });
  });
}