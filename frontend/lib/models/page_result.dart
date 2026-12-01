class PageResult<T> {
  final List<T> items;
  final int page;
  final int totalPages;
  final int totalElements;

  PageResult({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.totalElements,
  });
}
