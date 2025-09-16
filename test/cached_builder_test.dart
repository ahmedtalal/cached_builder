import 'package:connectivity_plus_wrapper/connectivity_plus_wrapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cached_builder/cached_builder.dart';

import 'test_utils/mock_connectivity_wrapper.dart';

void main() {
  group('CachedBuilder', () {
    late MockConnectivityWrapper mockConnectivity;

    setUp(() {
      mockConnectivity = MockConnectivityWrapper();
    });

    tearDown(() {
      mockConnectivity.dispose();
    });

    testWidgets('shows loading state initially', (tester) async {
      // Arrange
      Future<String> future() async {
        await Future.delayed(const Duration(milliseconds: 100));
        return 'data';
      }

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: CachedBuilder(
            future: future,
            builder: (data, isFromCache) => Text(data),
            connectivityWrapper: mockConnectivity,
          ),
        ),
      );

      // Assert - Should show loading initially
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows data when future completes', (tester) async {
      // Arrange
      const expectedData = 'test-data';
      Future<String> future() async => expectedData;

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: CachedBuilder(
            future: future,
            builder: (data, isFromCache) => Text('$data-$isFromCache'),
            connectivityWrapper: mockConnectivity,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Assert
      expect(find.text('$expectedData-false'), findsOneWidget);
    });

    testWidgets('shows error state when future fails', (tester) async {
      // Arrange
      Future<String> future() async {
        throw Exception('Test error');
      }

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: CachedBuilder(
            future: future,
            builder: (data, isFromCache) => Text(data),
            connectivityWrapper: mockConnectivity,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Error: Exception: Test error'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('retry button works correctly', (tester) async {
      // Arrange
      var callCount = 0;
      Future<String> future() async {
        callCount++;
        if (callCount == 1) {
          throw Exception('First attempt fails');
        }
        return 'success';
      }

      await tester.pumpWidget(
        MaterialApp(
          home: CachedBuilder(
            future: future,
            builder: (data, isFromCache) => Text(data),
            connectivityWrapper: mockConnectivity,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Act - Tap retry button
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('success'), findsOneWidget);
      expect(callCount, equals(2));
    });

    testWidgets('shows offline indicator when data is from cache', (tester) async {
      // Arrange
      const cachedData = 'cached-data';
      var firstCall = true;
      
      Future<String> future() async {
        if (firstCall) {
          firstCall = false;
          return cachedData;
        }
        await Future.delayed(const Duration(milliseconds: 100));
        return 'fresh-data';
      }

      // First load to cache data
      await tester.pumpWidget(
        MaterialApp(
          home: CachedBuilder(
            future: future,
            builder: (data, isFromCache) => Column(
              children: [
                if (isFromCache) const Text('Cached Indicator'),
                Text(data),
              ],
            ),
            connectivityWrapper: mockConnectivity,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Simulate going offline and reloading
      when(() => mockConnectivity.currentStatus).thenAnswer(
        (_) async => ConnectionStatus.disconnected,
      );
      when(() => mockConnectivity.isReallyConnected).thenAnswer(
        (_) async => false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CachedBuilder(
            future: future,
            builder: (data, isFromCache) => Column(
              children: [
                if (isFromCache) const Text('Cached Indicator'),
                Text(data),
              ],
            ),
            connectivityWrapper: mockConnectivity,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Cached Indicator'), findsOneWidget);
      expect(find.text(cachedData), findsOneWidget);
    });

    testWidgets('respects custom error widget', (tester) async {
      // Arrange
      Future<String> future() async {
        throw Exception('Custom error');
      }

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: CachedBuilder(
            future: future,
            builder: (data, isFromCache) => Text(data),
            error: (error, retry, status) => Column(
              children: [
                Text('Custom: $error'),
                Text('Status: ${status?.description}'),
                ElevatedButton(
                  onPressed: retry,
                  child: const Text('Custom Retry'),
                ),
              ],
            ),
            connectivityWrapper: mockConnectivity,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Custom: Exception: Custom error'), findsOneWidget);
      expect(find.text('Custom Retry'), findsOneWidget);
    });
  });
}