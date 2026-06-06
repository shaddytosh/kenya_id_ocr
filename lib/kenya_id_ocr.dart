/// Kenya ID OCR — scan and parse Kenyan National ID cards.
library kenya_id_ocr;

export 'src/kenya_id_result.dart';
export 'src/kenya_id_reader.dart';
export 'src/kenya_id_scanner.dart';
// Parser is intentionally not exported — internal use only.
// Expose it if you want users to do custom text parsing:
// export 'src/kenya_id_parser.dart';