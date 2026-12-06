import 'package:flutter_test/flutter_test.dart';
import 'package:tamilnadu_land_intelligence/features/documents/domain/document_page_sequence.dart';

void main() {
  test('sorts page numbers and removes duplicates', () {
    final sequence = DocumentPageSequence([3, 1, 2, 2, 1]);
    expect(sequence.pageNumbers, [1, 2, 3]);
    expect(sequence.length, 3);
  });

  test('selects the requested page or defaults to the first page', () {
    final sequence = DocumentPageSequence([4, 2, 8]);
    expect(sequence.indexFor(8), 2);
    expect(sequence.indexFor(null), 0);
  });

  test(
    'falls back to the first page for an unknown selection and bounds page lookup',
    () {
      final sequence = DocumentPageSequence([2, 5]);
      expect(sequence.indexFor(99), 0);
      expect(sequence.pageAt(-1), isNull);
      expect(sequence.pageAt(2), isNull);
      expect(sequence.pageAt(1), 5);
    },
  );

  test('rejects zero and negative page numbers', () {
    expect(() => DocumentPageSequence([1, 0]), throwsArgumentError);
    expect(() => DocumentPageSequence([-1]), throwsArgumentError);
  });
}
