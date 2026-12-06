import 'package:flutter/material.dart';

class DocumentPageNavigator extends StatelessWidget {
  const DocumentPageNavigator({
    required this.pageNumbers,
    required this.currentIndex,
    required this.pageLabel,
    required this.previousPageLabel,
    required this.nextPageLabel,
    required this.onChanged,
    super.key,
  });

  final List<int> pageNumbers;
  final int currentIndex;
  final String pageLabel;
  final String previousPageLabel;
  final String nextPageLabel;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    if (pageNumbers.isEmpty ||
        currentIndex < 0 ||
        currentIndex >= pageNumbers.length) {
      return const SizedBox.shrink();
    }

    final currentPage = pageNumbers[currentIndex];
    return Row(
      children: [
        IconButton(
          tooltip: previousPageLabel,
          onPressed: currentIndex > 0
              ? () => onChanged(currentIndex - 1)
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Semantics(
            label: '$pageLabel $currentPage',
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: currentPage,
                isExpanded: true,
                alignment: AlignmentDirectional.center,
                items: [
                  for (final page in pageNumbers)
                    DropdownMenuItem<int>(
                      value: page,
                      child: Text('$pageLabel $page'),
                    ),
                ],
                onChanged: (page) {
                  if (page == null) return;
                  final index = pageNumbers.indexOf(page);
                  if (index >= 0) onChanged(index);
                },
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: nextPageLabel,
          onPressed: currentIndex < pageNumbers.length - 1
              ? () => onChanged(currentIndex + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
