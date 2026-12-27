import 'dart:typed_data';

const cvExtensions = ['pdf', 'doc', 'docx'];

String? validateCv(String name, int size) {
  if (!name.contains('.') ||
      !cvExtensions.contains(name.split('.').last.toLowerCase())) {
    return 'Format CV harus PDF, DOC, atau DOCX';
  }
  if (size > 2 * 1024 * 1024) return 'Ukuran CV maksimal 2 MB';
  if (size == 0) return 'File CV kosong';
  return null;
}

class UploadFile {
  final String name;
  final Uint8List bytes;
  UploadFile({required this.name, required this.bytes});
}
