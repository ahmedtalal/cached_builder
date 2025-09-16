import 'package:flutter_test/flutter_test.dart';
import 'package:cached_builder/src/utils/retry_handler.dart';

void main() {
  group('RetryHandler', () {
    test('succeeds on first attempt', () async {
      // Arrange
      final handler = RetryHandler(maxRetries: 3);
      var attemptCount = 0;
      
      Future<String> action() async {
        attemptCount++;
        return 'success';
      }

      // Act
      final result = await handler.executeWithRetry(action);

      // Assert
      expect(result, equals('success'));
      expect(attemptCount, equals(1));
    });

    test('retries and succeeds after failures', () async {
      // Arrange
      final handler = RetryHandler(maxRetries: 3);
      var attemptCount = 0;
      
      Future<String> action() async {
        attemptCount++;
        if (attemptCount < 3) {
          throw Exception('Temporary failure');
        }
        return 'success';
      }

      // Act
      final result = await handler.executeWithRetry(action);

      // Assert
      expect(result, equals('success'));
      expect(attemptCount, equals(3));
    });

    test('fails after max retries', () async {
      // Arrange
      final handler = RetryHandler(maxRetries: 2);
      var attemptCount = 0;
      
      Future<String> action() async {
        attemptCount++;
        throw Exception('Permanent failure');
      }

      // Act & Assert
      expect(() => handler.executeWithRetry(action), throwsException);
      expect(attemptCount, equals(3)); // Initial + 2 retries
    });

    test('calls onRetry callback for each retry', () async {
      // Arrange
      final handler = RetryHandler(maxRetries: 2);
      var retryCallCount = 0;
      var lastError;
      var lastAttempt;
      
      Future<String> action() async {
        throw Exception('Test error');
      }

      // Act & Assert
      await expectLater(
        () => handler.executeWithRetry(
          action,
          onRetry: (attempt, error) {
            retryCallCount++;
            lastAttempt = attempt;
            lastError = error;
          },
        ),
        throwsException,
      );

      expect(retryCallCount, equals(2));
      expect(lastAttempt, equals(2));
      expect(lastError, isA<Exception>());
    });

    test('respects custom retry delay', () async {
      // Arrange
      final handler = RetryHandler(
        maxRetries: 2,
        retryDelay: (attempt) => Duration(milliseconds: attempt * 100),
      );
      final delays = <Duration>[];
      final stopwatch = Stopwatch();
      
      Future<String> action() async {
        if (stopwatch.isRunning) {
          delays.add(stopwatch.elapsed);
          stopwatch.reset();
        } else {
          stopwatch.start();
        }
        throw Exception('Test error');
      }

      // Act & Assert
      await expectLater(() => handler.executeWithRetry(action), throwsException);

      // Should have delays of approximately 100ms and 200ms
      expect(delays, hasLength(2));
      expect(delays[0].inMilliseconds, greaterThanOrEqualTo(90));
      expect(delays[1].inMilliseconds, greaterThanOrEqualTo(190));
    });
  });
}