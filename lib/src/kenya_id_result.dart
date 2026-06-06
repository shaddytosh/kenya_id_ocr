/// Holds extracted data from a Kenyan National ID front side.
class KenyaIdResult {
  /// e.g. "12345678"
  final String? idNumber;

  /// Full name as printed (e.g. "KAMAU JOHN MWANGI")
  final String? fullName;

  /// Date of birth as printed (e.g. "01.01.1990")
  final String? dateOfBirth;

  /// Parsed DateTime from [dateOfBirth], null if unparseable
  final DateTime? dateOfBirthParsed;

  /// District of birth (e.g. "NAIROBI")
  final String? districtOfBirth;

  /// Gender — "M" or "F", null if not found
  final String? gender;

  /// Raw OCR text for debugging / custom parsing
  final String rawText;

  /// Confidence score 0.0–1.0 based on how many fields were found
  final double confidence;

  const KenyaIdResult({
    this.idNumber,
    this.fullName,
    this.dateOfBirth,
    this.dateOfBirthParsed,
    this.districtOfBirth,
    this.gender,
    required this.rawText,
    required this.confidence,
  });

  /// True if at minimum the ID number and full name were extracted
  bool get isValid => idNumber != null && fullName != null;

  @override
  String toString() => 'KenyaIdResult('
      'idNumber: $idNumber, '
      'fullName: $fullName, '
      'dob: $dateOfBirth, '
      'district: $districtOfBirth, '
      'gender: $gender, '
      'confidence: ${(confidence * 100).toStringAsFixed(0)}%)';

  Map<String, dynamic> toMap() => {
    'id_number': idNumber,
    'full_name': fullName,
    'date_of_birth': dateOfBirth,
    'district_of_birth': districtOfBirth,
    'gender': gender,
    'confidence': confidence,
  };
}