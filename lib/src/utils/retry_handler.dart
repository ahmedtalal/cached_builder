class RetryHandler {
  final int maxRetries;
  final Duration Function(int attempt) retryDelay;

  RetryHandler({
    this.maxRetries = 3,
    Duration Function(int attempt)? retryDelay,
  }) : retryDelay = retryDelay ?? 
        ((attempt) => Duration(seconds: attempt * 2));

  Future<T> executeWithRetry<T>(
    Future<T> Function() action, {
    Function(int attempt, Exception error)? onRetry,
  }) async {
    int attempt = 0;
    
    while (true) {
      try {
        return await action();
      } catch (error) {
        attempt++;
        
        if (attempt > maxRetries) {
          rethrow;
        }
        
        if (onRetry != null) {
          onRetry(attempt, error as Exception);
        }
        
        await Future.delayed(retryDelay(attempt));
      }
    }
  }
}