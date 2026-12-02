import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/document_artifact.dart';
import '../domain/document_import_repository.dart';

class LocalDocumentArtifactRepository implements DocumentArtifactRepository {
  LocalDocumentArtifactRepository({
    Directory? rootDirectory,
    this.maxFileBytes = 50 * 1024 * 1024,
  }) : _providedRoot = rootDirectory;

  final Directory? _providedRoot;
  final int maxFileBytes;

  Future<Directory> get _root async =>
      _providedRoot ?? await getApplicationSupportDirectory();

  @override
  Future<List<DocumentArtifact>> getAll() async {
    final root = await _root;
    final index = File('${root.path}/document-index.json');
    final backup = File('${root.path}/document-index.bak');
    if (!await index.exists() && await backup.exists()) {
      await backup.rename(index.path);
    } else if (await index.exists() && await backup.exists()) {
      await backup.delete();
    }
    if (!await index.exists()) return const [];

    try {
      final decoded = jsonDecode(await index.readAsString());
      if (decoded is! List) {
        throw const DocumentImportFailure('invalid_index');
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(DocumentArtifact.fromJson)
          .where((artifact) =>
              artifact.lifecycleState == DocumentLifecycleState.active)
          .toList(growable: false);
    } on FormatException {
      throw const DocumentImportFailure('invalid_index');
    }
  }

  @override
  Future<DocumentArtifact> importFile({
    required String caseId,
    required DocumentImportSource source,
  }) async {
    if (caseId.trim().isEmpty) {
      throw const DocumentImportFailure('missing_case');
    }

    final declaredLength = await source.length();
    if (declaredLength <= 0) {
      throw const DocumentImportFailure('empty_file');
    }
    if (declaredLength > maxFileBytes) {
      throw const DocumentImportFailure('file_too_large');
    }

    final id = _newId();
    final root = await _root;
    final directory = Directory('${root.path}/documents/$id');
    await directory.create(recursive: true);
    final temporary = File('${directory.path}/original.part');

    try {
      final result = await _copyAndVerify(source, temporary, declaredLength);
      final extension = switch (result.mediaType) {
        DocumentMediaType.pdf => 'pdf',
        DocumentMediaType.jpeg => 'jpg',
        DocumentMediaType.png => 'png',
        DocumentMediaType.webp => 'webp',
      };
      final original = File('${directory.path}/original.$extension');
      await temporary.rename(original.path);

      final artifact = DocumentArtifact(
        id: id,
        caseId: caseId,
        originalFileName: source.name,
        mediaType: result.mediaType,
        byteLength: result.byteLength,
        sha256: result.sha256,
        relativeStoragePath: 'documents/$id/original.$extension',
        importedAt: DateTime.now().toUtc(),
        integrityState: DocumentIntegrityState.verified,
      );

      final existing = await getAll();
      await _writeIndex(root, [...existing, artifact]);
      return artifact;
    } catch (_) {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
      rethrow;
    }
  }

  Future<_CopyResult> _copyAndVerify(
    DocumentImportSource source,
    File destination,
    int declaredLength,
  ) async {
    final output = destination.openWrite();
    final digestSink = AccumulatorSink<Digest>();
    final digestInput = sha256.startChunkedConversion(digestSink);
    final prefix = <int>[];
    var copied = 0;

    try {
      await for (final chunk in source.openRead()) {
        copied += chunk.length;
        if (copied > maxFileBytes || copied > declaredLength) {
          throw const DocumentImportFailure('file_size_changed');
        }
        if (prefix.length < 1024) {
          prefix.addAll(chunk.take(1024 - prefix.length));
        }
        digestInput.add(chunk);
        output.add(chunk);
      }
      digestInput.close();
      await output.flush();
      await output.close();
    } catch (_) {
      await output.close();
      rethrow;
    }

    if (copied != declaredLength) {
      throw const DocumentImportFailure('file_size_changed');
    }

    final mediaType = detectMediaType(prefix);
    if (mediaType == null) {
      throw const DocumentImportFailure('unsupported_or_invalid_file');
    }

    return _CopyResult(
      mediaType: mediaType,
      byteLength: copied,
      sha256: digestSink.events.single.toString(),
    );
  }

  static DocumentMediaType? detectMediaType(List<int> bytes) {
    for (var offset = 0; offset <= bytes.length - 5; offset++) {
      if (String.fromCharCodes(bytes.skip(offset).take(5)) == '%PDF-') {
        return DocumentMediaType.pdf;
      }
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return DocumentMediaType.jpeg;
    }
    const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (bytes.length >= png.length &&
        List.generate(png.length, (i) => bytes[i])
            .asMap()
            .entries
            .every((entry) => entry.value == png[entry.key])) {
      return DocumentMediaType.png;
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return DocumentMediaType.webp;
    }
    return null;
  }

  @override
  Future<String> getOriginalPath(String artifactId) async {
    if (!_isValidId(artifactId)) {
      throw const DocumentImportFailure('document_not_found');
    }
    final artifacts = await getAll();
    final matches = artifacts.where((item) => item.id == artifactId);
    if (matches.isEmpty) {
      throw const DocumentImportFailure('document_not_found');
    }
    final artifact = matches.first;
    final extension = _extensionFor(artifact.mediaType);
    final expectedPath = 'documents/$artifactId/original.$extension';
    if (artifact.relativeStoragePath != expectedPath) {
      throw const DocumentImportFailure('invalid_document_path');
    }
    final root = await _root;
    final file = File('${root.path}/$expectedPath');
    if (!await file.exists()) {
      throw const DocumentImportFailure('document_file_missing');
    }
    return file.path;
  }

  @override
  Future<void> delete(String artifactId) async {
    final root = await _root;
    final artifacts = await getAll();
    final target = artifacts.where((item) => item.id == artifactId);
    if (target.isEmpty || !_isValidId(artifactId)) return;

    final directory = Directory('${root.path}/documents/$artifactId');
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
    await _writeIndex(
      root,
      artifacts.where((item) => item.id != artifactId).toList(),
    );
  }

  Future<void> _writeIndex(
    Directory root,
    List<DocumentArtifact> artifacts,
  ) async {
    final index = File('${root.path}/document-index.json');
    final temporary = File('${root.path}/document-index.tmp');
    final backup = File('${root.path}/document-index.bak');
    await temporary.writeAsString(
      jsonEncode(artifacts.map((item) => item.toJson()).toList()),
      flush: true,
    );
    if (await backup.exists()) await backup.delete();
    if (await index.exists()) await index.rename(backup.path);
    try {
      await temporary.rename(index.path);
      if (await backup.exists()) await backup.delete();
    } catch (_) {
      if (await backup.exists() && !(await index.exists())) {
        await backup.rename(index.path);
      }
      rethrow;
    }
  }

  static bool _isValidId(String value) =>
      RegExp(r'^[a-f0-9]{32}
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}

class _CopyResult {
  const _CopyResult({
    required this.mediaType,
    required this.byteLength,
    required this.sha256,
  });

  final DocumentMediaType mediaType;
  final int byteLength;
  final String sha256;
}
).hasMatch(value);

  static String _extensionFor(DocumentMediaType mediaType) => switch (mediaType) {
        DocumentMediaType.pdf => 'pdf',
        DocumentMediaType.jpeg => 'jpg',
        DocumentMediaType.png => 'png',
        DocumentMediaType.webp => 'webp',
      };

  static String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}

class _CopyResult {
  const _CopyResult({
    required this.mediaType,
    required this.byteLength,
    required this.sha256,
  });

  final DocumentMediaType mediaType;
  final int byteLength;
  final String sha256;
}
