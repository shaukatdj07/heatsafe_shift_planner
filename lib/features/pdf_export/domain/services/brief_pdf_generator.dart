import 'dart:typed_data';

import '../entities/daily_brief.dart';

abstract interface class BriefPdfGenerator {
  Future<Uint8List> generate(DailyBrief brief);
}
