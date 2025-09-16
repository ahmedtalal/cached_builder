import 'package:flutter_test/flutter_test.dart';
import 'package:cached_builder/src/storage/memory_storage.dart';

void main() {
  group('MemoryStorage', () {
    late MemoryStorage storage;

    setUp(() {
      storage = MemoryStorage(maxItems: 3);
    });

    test('stores and retrieves data correctly', () {
      // Arrange
      const key = 'test-key';
      const data = {'test': 'data'};

      // Act
      storage.store(key, data);
      final result = storage.retrieve(key);

      // Assert
      expect(result, equals(data));
    });

    test('returns null for non-existent key', () {
      // Act
      final result = storage.retrieve('non-existent');

      // Assert
      expect(result, isNull);
    });

    test('removes expired items', () {
      // Arrange
      const key = 'expired-key';
      const data = 'expired-data';

      // Act - Store with immediate expiry
      storage.store(key, data, expiry: Duration.zero);
      final result = storage.retrieve(key);

      // Assert
      expect(result, isNull);
    });

    test('respects maxItems limit using LRU policy', () {
      // Arrange
      storage.store('key1', 'data1');
      storage.store('key2', 'data2');
      storage.store('key3', 'data3');

      // Access key1 to make it recently used
      storage.retrieve('key1');

      // Act - Add fourth item, should remove key2 (least recently used)
      storage.store('key4', 'data4');

      // Assert
      expect(storage.retrieve('key1'), equals('data1')); // Recently used
      expect(storage.retrieve('key2'), isNull); // Should be removed (LRU)
      expect(storage.retrieve('key3'), equals('data3'));
      expect(storage.retrieve('key4'), equals('data4'));
    });

    test('invalidate removes specific key', () {
      // Arrange
      storage.store('key1', 'data1');
      storage.store('key2', 'data2');

      // Act
      storage.invalidate('key1');

      // Assert
      expect(storage.retrieve('key1'), isNull);
      expect(storage.retrieve('key2'), equals('data2'));
    });

    test('clear removes all items', () {
      // Arrange
      storage.store('key1', 'data1');
      storage.store('key2', 'data2');

      // Act
      storage.clear();

      // Assert
      expect(storage.retrieve('key1'), isNull);
      expect(storage.retrieve('key2'), isNull);
    });
  });
}