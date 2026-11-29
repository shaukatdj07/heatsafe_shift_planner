import 'dart:typed_data';

import 'package:printing/printing.dart';

import '../../domain/services/brief_output.dart';

class PrintingBriefOutput implements BriefOutput {
  @override
  Future<void> share({required Uint8List bytes, required String filename}) {
    return Printing.sharePdf(bytes: bytes, filename: filename);
  }

  @override
  Future<void> printDocument({required Uint8List bytes, required String name}) async {
    await Printing.layoutPdf(
      name: name,
      dynamicLayout: false,
      onLayout: (_) async => bytes,
    );
  }
}
