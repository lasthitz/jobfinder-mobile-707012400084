import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';

import '../models/upload_file.dart';

Stream<bool> networkChanges() => Connectivity().onConnectivityChanged.map(
  (values) => values.any((v) => v != ConnectivityResult.none),
);

Future<UploadFile?> pickCv() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: cvExtensions,
  );
  if (file == null) return null;
  final size = await file.length();
  final problem = size == null ? null : validateCv(file.name, size);
  if (problem != null) throw FormatException(problem);
  return UploadFile(name: file.name, bytes: await file.readAsBytes());
}
