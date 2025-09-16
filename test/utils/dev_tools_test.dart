import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cached_builder/src/utils/dev_tools.dart';

void main() {
  group('CacheDevTools', () {
    testWidgets('displays cache information correctly', (tester) async {
      // Arrange
      const cacheInfo = {
        'memoryItems': 5,
        'persistentEnabled': true,
        'connectivityIntegrated': true,
      };

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CacheDevTools(cacheInfo: cacheInfo),
          ),
        ),
      );

      // Assert
      expect(find.text('Cache Debug Info'), findsOneWidget);
      expect(find.text('Items in cache: 5'), findsOneWidget);
      expect(find.text('Memory usage: null'), findsOneWidget);
    });

    testWidgets('displays cache keys when provided', (tester) async {
      // Arrange
      const cacheInfo = {
        'memoryItems': 2,
        'keys': ['key1', 'key2'],
      };

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CacheDevTools(cacheInfo: cacheInfo),
          ),
        ),
      );

      // Assert
      expect(find.text('- key1'), findsOneWidget);
      expect(find.text('- key2'), findsOneWidget);
    });
  });
}