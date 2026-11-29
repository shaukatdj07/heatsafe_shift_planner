import 'dart:typed_data';

abstract interface class BriefOutput {
  Future<void> share({required Uint8List bytes, required String filename});

  Future<void> printDocument({required Uint8List bytes, required String name});
}
