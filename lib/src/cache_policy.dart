class CachePolicy {
  final Duration expiry;
  final int maxItems;
  final bool staleWhileRevalidate;
  final bool persistent;

  const CachePolicy({
    this.expiry = const Duration(minutes: 5),
    this.maxItems = 100,
    this.staleWhileRevalidate = false,
    this.persistent = false,
  });

  CachePolicy copyWith({
    Duration? expiry,
    int? maxItems,
    bool? staleWhileRevalidate,
    bool? persistent,
  }) {
    return CachePolicy(
      expiry: expiry ?? this.expiry,
      maxItems: maxItems ?? this.maxItems,
      staleWhileRevalidate: staleWhileRevalidate ?? this.staleWhileRevalidate,
      persistent: persistent ?? this.persistent,
    );
  }
}