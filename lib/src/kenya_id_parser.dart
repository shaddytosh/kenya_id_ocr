import 'kenya_id_result.dart';

/// Parses raw OCR text into a [KenyaIdResult].
/// Handles common ML Kit misreads on Kenyan ID layout.
class KenyaIdParser {
  // ID number: 7–9 digits, usually on its own line after "ID NO." or "NAMBARI YA KITAMBULISHO"
  static final _idNumberRe = RegExp(r'\b(\d{7,9})\b');

  // Date: DD.MM.YYYY or DD/MM/YYYY or DD-MM-YYYY
  static final _dobRe = RegExp(r'\b(\d{2})[./\-](\d{2})[./\-](\d{4})\b');

  // Gender: standalone M or F, or SEX/JINSI label followed by M/F
  static final _genderRe = RegExp(
    r'(?:SEX|JINSI)[:\s]*([MF])|(?<!\w)([MF])(?!\w)',
    caseSensitive: false,
  );

  // Known Kenyan counties / districts — extend as needed
  static const _knownDistricts = [
    'NAIROBI', 'MOMBASA', 'KISUMU', 'NAKURU', 'ELDORET', 'THIKA',
    'MALINDI', 'KITALE', 'GARISSA', 'KAKAMEGA', 'NYERI', 'MERU',
    'KISII', 'KERICHO', 'EMBU', 'MACHAKOS', 'KILIFI', 'KWALE',
    'LAMU', 'TANA RIVER', 'ISIOLO', 'MARSABIT', 'MOYALE', 'WAJIR',
    'MANDERA', 'TURKANA', 'WEST POKOT', 'SAMBURU', 'TRANS NZOIA',
    'UASIN GISHU', 'ELGEYO MARAKWET', 'NANDI', 'BARINGO', 'LAIKIPIA',
    'NAKURU', 'NAROK', 'KAJIADO', 'KERICHO', 'BOMET', 'KAKAMEGA',
    'VIHIGA', 'BUNGOMA', 'BUSIA', 'SIAYA', 'KISUMU', 'HOMA BAY',
    'MIGORI', 'KISII', 'NYAMIRA', 'NAIROBI CITY', 'MURANGA',
    'KIAMBU', 'NYANDARUA', 'NYERI', 'KIRINYAGA', 'MERU', 'THARAKA NITHI',
    'EMBU', 'KITUI', 'MACHAKOS', 'MAKUENI',
  ];

  KenyaIdResult parse(String rawText) {
    final lines = _cleanLines(rawText);
    final joined = lines.join(' ');

    final idNumber = _extractIdNumber(lines);
    final fullName = _extractFullName(lines);
    final dob = _extractDob(joined);
    final district = _extractDistrict(joined);
    final gender = _extractGender(joined);

    final found = [idNumber, fullName, dob.$1, district, gender]
        .where((v) => v != null)
        .length;
    final confidence = found / 5.0;

    return KenyaIdResult(
      idNumber: idNumber,
      fullName: fullName,
      dateOfBirth: dob.$1,
      dateOfBirthParsed: dob.$2,
      districtOfBirth: district,
      gender: gender,
      rawText: rawText,
      confidence: confidence,
    );
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  List<String> _cleanLines(String text) {
    return text
        .split('\n')
        .map((l) => l.trim().toUpperCase())
    // Fix common ML Kit misreads: O→0 in digit-only contexts is handled per-field
        .where((l) => l.isNotEmpty)
        .toList();
  }

  String? _extractIdNumber(List<String> lines) {
    // Look for a line that is (or contains) exactly 7–9 digits
    // Prioritise lines near "NAMBARI" or "ID" keywords
    for (final line in lines) {
      if (RegExp(r'^[IO\d]{7,9}$').hasMatch(line)) {
        // Fix I→1 and O→0 misreads in digit-only line
        return _fixDigits(line);
      }
    }
    // Fallback: regex anywhere
    final m = _idNumberRe.firstMatch(lines.join(' '));
    return m?.group(1);
  }

  String? _extractFullName(List<String> lines) {
    // The name block on a Kenyan ID is 1–3 lines of ALL-CAPS words
    // It appears between the ID number line and the DOB line
    // Strategy: collect consecutive ALL-CAPS alpha lines (2+ words or long single word)
    final nameCandidates = <String>[];

    for (final line in lines) {
      // Skip known label lines
      if (_isLabelLine(line)) continue;
      // Skip lines with digits (id numbers, dates)
      if (line.contains(RegExp(r'\d'))) continue;
      // Must be all alpha + spaces
      if (!RegExp(r'^[A-Z\s]+$').hasMatch(line)) continue;
      // At least 3 chars
      if (line.length < 3) continue;

      nameCandidates.add(line.trim());
    }

    if (nameCandidates.isEmpty) return null;

    // Take up to 3 consecutive candidate lines and join
    return nameCandidates.take(3).join(' ').trim();
  }

  (String?, DateTime?) _extractDob(String text) {
    final m = _dobRe.firstMatch(text);
    if (m == null) return (null, null);

    final raw = m.group(0)!;
    try {
      final day = int.parse(m.group(1)!);
      final month = int.parse(m.group(2)!);
      final year = int.parse(m.group(3)!);
      final dt = DateTime(year, month, day);
      return (raw, dt);
    } catch (_) {
      return (raw, null);
    }
  }

  String? _extractDistrict(String text) {
    for (final d in _knownDistricts) {
      if (text.contains(d)) return d;
    }
    // Fallback: look for "DISTRICT" or "WILAYA" label and grab the next word
    final m = RegExp(r'(?:DISTRICT|WILAYA)[:\s]+([A-Z]+(?:\s[A-Z]+)?)')
        .firstMatch(text);
    return m?.group(1);
  }

  String? _extractGender(String text) {
    final m = _genderRe.firstMatch(text);
    if (m == null) return null;
    return (m.group(1) ?? m.group(2))?.toUpperCase();
  }

  bool _isLabelLine(String line) {
    const labels = [
      'REPUBLIC OF KENYA', 'JAMHURI YA KENYA',
      'NATIONAL IDENTITY CARD', 'KITAMBULISHO CHA TAIFA',
      'ID NO', 'NAMBARI', 'DATE OF BIRTH', 'TAREHE YA KUZALIWA',
      'PLACE OF BIRTH', 'MAHALI PA KUZALIWA', 'SEX', 'JINSIA',
      'DISTRICT', 'WILAYA', 'DIVISION', 'LOCATION', 'SUB LOCATION',
    ];
    return labels.any((l) => line.contains(l));
  }

  /// Replace I→1 and O→0 in strings that should be digit-only
  String _fixDigits(String s) =>
      s.replaceAll('I', '1').replaceAll('O', '0').replaceAll('l', '1');
}