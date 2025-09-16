import 'dart:collection';

class MemoryStorage {
  final LinkedHashMap<String, _CacheItem> cache = LinkedHashMap();
  final int maxItems;

  MemoryStorage({this.maxItems = 100});

  void store(String key, dynamic data, {Duration? expiry}) {
    _cleanUp();
    
    cache[key] = _CacheItem(
      data: data,
      expiry: expiry != null ? DateTime.now().add(expiry) : null,
    );

    // Move to end to mark as recently used
    final value = cache.remove(key);
    if (value != null) {
      cache[key] = value;
    }
  }

  dynamic retrieve(String key) {
    final item = cache[key];
    if (item == null) return null;
    
    if (item.isExpired) {
      cache.remove(key);
      return null;
    }

    // Move to end to mark as recently used
    final value = cache.remove(key);
    if (value != null) {
      cache[key] = value;
    }

    return item.data;
  }

  void invalidate(String key) {
    cache.remove(key);
  }

  void clear() {
    cache.clear();
  }

  void _cleanUp() {
    // Remove expired items
    cache.removeWhere((key, item) => item.isExpired);
    
    // Remove oldest items if over limit
    while (cache.length > maxItems) {
      final firstKey = cache.keys.first;
      cache.remove(firstKey);
    }
  }
}

class _CacheItem {
  final dynamic data;
  final DateTime? expiry;

  _CacheItem({required this.data, this.expiry});

  bool get isExpired => expiry != null && DateTime.now().isAfter(expiry!);
}