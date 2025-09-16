import 'package:connectivity_plus_wrapper/connectivity_plus_wrapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cached_builder/src/cache_manager.dart';
import 'package:cached_builder/src/cache_policy.dart';

import 'test_utils/mock_connectivity_wrapper.dart';

void main() {
  group('CacheManager', () {
    late CacheManager cacheManager;
    late MockConnectivityWrapper mockConnectivity;

    setUp(() async {
      mockConnectivity = MockConnectivityWrapper();
      cacheManager = CacheManager(
        connectivityWrapper: mockConnectivity,
        maxMemoryItems: 2,
      );
      await cacheManager.init();
    });

    tearDown(() {
      mockConnectivity.dispose();
    });

    test('returns fresh data when no cache exists', () async {
      // Arrange
      const key = 'test-key';
      const expectedData = {'fresh': 'data'};
      Future<dynamic> fetchFunction() async => expectedData;

      // Act
      final result = await cacheManager.getOrFetch(key, fetchFunction);

      // Assert
      expect(result, equals(expectedData));
    });

    test('returns cached data when available', () async {
      // Arrange
      const key = 'test-key';
      const cachedData = {'cached': 'data'};
      var fetchCount = 0;
      
      Future<dynamic> fetchFunction() async {
        fetchCount++;
        return {'fresh': 'data'};
      }

      // Store data first
      await cacheManager.getOrFetch(key, () async => cachedData);
      
      // Act - Should return cached data
      final result = await cacheManager.getOrFetch(key, fetchFunction);

      // Assert
      expect(result, equals(cachedData));
      expect(fetchCount, 0); // Should not call fetch function
    });

    test('performs stale-while-revalidate', () async {
      // Arrange
      const key = 'test-key';
      const cachedData = {'cached': 'data'};
      const freshData = {'fresh': 'data'};
      var fetchCount = 0;
      
      Future<dynamic> fetchFunction() async {
        fetchCount++;
        return freshData;
      }

      // Store initial data
      await cacheManager.getOrFetch(key, () async => cachedData);
      
      // Act - Get with stale-while-revalidate
      final policy = CachePolicy(staleWhileRevalidate: true);
      final result = await cacheManager.getOrFetch(key, fetchFunction, policy: policy);

      // Assert
      expect(result, equals(cachedData)); // Returns cached immediately
      expect(fetchCount, 1); // Should call fetch in background

      // Wait for background fetch to complete
      await Future.delayed(Duration.zero);
      
      // Verify fresh data is now cached
      final freshResult = await cacheManager.getOrFetch(key, () async => 'should-not-be-called');
      expect(freshResult, equals(freshData));
    });

    test('returns cached data when offline', () async {
      // Arrange
      const key = 'test-key';
      const cachedData = {'cached': 'data'};
      when(() => mockConnectivity.currentStatus).thenAnswer(
        (_) async => ConnectionStatus.disconnected,
      );
      when(() => mockConnectivity.isReallyConnected).thenAnswer(
        (_) async => false,
      );

      // Store data first
      await cacheManager.getOrFetch(key, () async => cachedData);
      
      // Act - Try to fetch while offline
      var fetchCalled = false;
      final result = await cacheManager.getOrFetch(
        key,
        () async {
          fetchCalled = true;
          return {'fresh': 'data'};
        },
      );

      // Assert
      expect(result, equals(cachedData));
      expect(fetchCalled, false); // Should not call fetch when offline
    });

    test('retries on failure according to retry policy', () async {
      // Arrange
      const key = 'test-key';
      var attemptCount = 0;
      final expectedData = {'success': 'data'};
      
      Future<dynamic> fetchFunction() async {
        attemptCount++;
        if (attemptCount < 3) {
          throw Exception('Temporary failure');
        }
        return expectedData;
      }

      // Act
      final result = await cacheManager.getOrFetch(key, fetchFunction);

      // Assert
      expect(result, equals(expectedData));
      expect(attemptCount, 3); // Should retry 3 times
    });

    test('invalidates specific key', () async {
      // Arrange
      const key = 'test-key';
      const data = {'test': 'data'};
      
      await cacheManager.getOrFetch(key, () async => data);
      
      // Act
      cacheManager.invalidate(key);
      final result = await cacheManager.getOrFetch(
        key, 
        () async => 'fresh-data',
      );

      // Assert
      expect(result, equals('fresh-data')); // Should fetch fresh data
    });
  });
}