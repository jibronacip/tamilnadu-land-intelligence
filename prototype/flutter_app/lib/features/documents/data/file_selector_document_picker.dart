import 'package:file_selector/file_selector.dart';

import '../domain/document_import_repository.dart';

class FileSelectorDocumentPicker {
  static const _supportedTypes = XTypeGroup(
    label: 'Property documents',
    extensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    mimeTypes: [
      'application/pdf',
      'image/jpeg',
      'image/png',
      'image/webp',
    ],
    uniformTypeIdentifiers: [
      'com.adobe.pdf',
      'public.jpeg',
      'public.png',
      'org.webmproject.webp',
    ],
  );

  Future<DocumentImportSource?> pickOne() async {
    final selected = await openFile(
      acceptedTypeGroups: const [_supportedTypes],
    );
    if (selected == null) return null;
    return _XFileDocumentImportSource(selected);
  }
}

class _XFileDocumentImportSource implements DocumentImportSource {
  const _XFileDocumentImportSource(this.file);

  final XFile file;

  @override
  String get name => file.name;

  @override
  Future<int> length() => file.length();

  @override
  Stream<List<int>> openRead() => file.openRead();
}
