class DocumentPageSequence {
  DocumentPageSequence(Iterable<int> pageNumbers)
    : pageNumbers = List.unmodifiable(pageNumbers.toSet().toList()..sort()) {
    if (this.pageNumbers.any((page) => page < 1)) {
      throw ArgumentError.value(
        pageNumbers,
        'pageNumbers',
        'Page numbers must be positive.',
      );
    }
  }

  final List<int> pageNumbers;

  bool get isEmpty => pageNumbers.isEmpty;
  int get length => pageNumbers.length;

  int indexFor(int? pageNumber) {
    if (pageNumbers.isEmpty) return -1;
    final index = pageNumbers.indexOf(pageNumber ?? pageNumbers.first);
    return index < 0 ? 0 : index;
  }

  int? pageAt(int index) =>
      index >= 0 && index < pageNumbers.length ? pageNumbers[index] : null;
}
