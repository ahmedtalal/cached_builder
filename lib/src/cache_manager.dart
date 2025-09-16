import 'dart:async';

import 'package:cached_builder/cached_builder.dart';
import 'package:connectivity_plus_wrapper/connectivity_plus_wrapper.dart';
import './storage/memory_storage.dart';
import './storage/persistent_storage.dart';
import './utils/retry_handler.dart';

class CacheManager {
  final MemoryStorage _memoryStorage;
  final PersistentStorage? _persistentStorage;
  final ConnectivityWrapper? _connectivityWrapper;
  final RetryHandler _retryHandler;
  StreamSubscription<ConnectionStatus>? _connectivitySubscription;

  CacheManager({
    int maxMemoryItems = 100,
    bool enablePersistence = false,
    RetryHandler? retryHandler,
    ConnectivityWrapper? connectivityWrapper,
  })  : _memoryStorage = MemoryStorage(maxItems: maxMemoryItems),
        _persistentStorage = enablePersistence ? PersistentStorage() : null,
        _retryHandler = retryHandler ?? RetryHandler(),
        _connectivityWrapper = connectivityWrapper;

  Future<void> init() async {
    if (_persistentStorage != null) {
      await PersistentStorage.init();
    }
    
    // Listen for connectivity changes to trigger revalidation when online
    _connectivitySubscription = _connectivityWrapper?.onStatusChange.listen((status) {
      if (status == ConnectionStatus.connected || 
          status == ConnectionStatus.restored) {
        _revalidateAllStaleData();
      }
    });
  }

  Future<dynamic> getOrFetch(
    String key,
    Future<dynamic> Function() fetchFunction, {
    CachePolicy? policy,
    Function(int attempt, Exception error)? onRetry,
  }) async {
    final cachePolicy = policy ?? const CachePolicy();
    
    // Try to get from cache first
    final cachedData = await _getFromCache(key, cachePolicy);
    
    // If we have cached data and policy allows stale data, return it immediately
    if (cachedData != null && cachePolicy.staleWhileRevalidate) {
      _revalidateInBackground(key, fetchFunction, cachePolicy);
      return cachedData;
    }

    // If offline and we have cached data, return it
    if (cachedData != null && !(await _isOnline())) {
      return cachedData;
    }

    // Fetch fresh data with retry logic (only when online)
    if (await _isOnline() || cachedData == null) {
      try {
        final freshData = await _retryHandler.executeWithRetry(
          fetchFunction,
          onRetry: onRetry,
        );
        
        _cacheData(key, freshData, cachePolicy);
        return freshData;
      } catch (error) {
        // If we have cached data and network request failed, return cached data
        if (cachedData != null) {
          return cachedData;
        }
        rethrow;
      }
    }

    return cachedData;
  }

  Future<dynamic> _getFromCache(String key, CachePolicy policy) async {
    // Try memory cache first
    var cachedData = _memoryStorage.retrieve(key);
    if (cachedData != null) return cachedData;

    // Try persistent storage if enabled
    if (policy.persistent && _persistentStorage != null) {
      cachedData = await _persistentStorage.retrieve(key);
      if (cachedData != null) {
        // Store in memory for faster access
        _memoryStorage.store(key, cachedData, expiry: policy.expiry);
        return cachedData;
      }
    }

    return null;
  }

  Future<void> _revalidateInBackground(
    String key,
    Future<dynamic> Function() fetchFunction,
    CachePolicy policy,
  ) async {
    // Only revalidate when online
    if (!await _isOnline()) return;

    try {
      final freshData = await fetchFunction();
      _cacheData(key, freshData, policy);
    } catch (error) {
      // Silently fail - we still have the stale data
    }
  }

  Future<void> _revalidateAllStaleData() async {
    // Implementation to revalidate all stale data when connection is restored
    // This would involve keeping track of keys that need revalidation
  }

  Future<bool> _isOnline() async {
    if (_connectivityWrapper != null) {
      final status = await _connectivityWrapper.currentStatus;
      return status.isConnected;
    }
    
    // Fallback: assume online if no connectivity wrapper provided
    return true;
  }

  void _cacheData(String key, dynamic data, CachePolicy policy) {
    _memoryStorage.store(key, data, expiry: policy.expiry);
    
    if (policy.persistent && _persistentStorage != null) {
      _persistentStorage.store(key, data, expiry: policy.expiry);
    }
  }

  void invalidate(String key) {
    _memoryStorage.invalidate(key);
    _persistentStorage?.invalidate(key);
  }

  void clear() {
    _memoryStorage.clear();
    _persistentStorage?.clear();
  }

  Map<String, dynamic> get debugInfo {
    return {
      'memoryItems': _memoryStorage.cache.length,
      'persistentEnabled': _persistentStorage != null,
      'connectivityIntegrated': _connectivityWrapper != null,
    };
  }

  void dispose() {
    _connectivitySubscription?.cancel();
  }
}