import 'dart:async';

import 'package:flutter/material.dart';
import 'package:connectivity_plus_wrapper/connectivity_plus_wrapper.dart';
import './cache_manager.dart';
import './cache_policy.dart';

class CachedBuilder<T> extends StatefulWidget {
  final Future<T> Function() future;
  final Widget Function(T data, bool isFromCache) builder;
  final Widget? loading;
  final Widget Function(
    Object error,
    VoidCallback retry,
    ConnectionStatus? connectionStatus,
  )?
  error;
  final String? k;
  final CachePolicy cachePolicy;
  final Function(int attempt, Exception error)? onRetry;
  final ConnectivityWrapper? connectivityWrapper;
  final bool showOfflineIndicator;

  const CachedBuilder({
    super.key,
    required this.future,
    required this.builder,
    this.loading,
    this.error,
    this.cachePolicy = const CachePolicy(),
    this.onRetry,
    this.connectivityWrapper,
    this.showOfflineIndicator = true,
    this.k,
  });

  @override
  State<CachedBuilder<T>> createState() => _CachedBuilderState<T>();
}

class _CachedBuilderState<T> extends State<CachedBuilder<T>> {
  late CacheManager _cacheManager;
  late Future<T> _future;
  bool _isFromCache = false;
  ConnectionStatus? _currentConnectionStatus;
  StreamSubscription<ConnectionStatus>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _initCacheManager();
    _loadData();
    _setupConnectivityListener();
  }

  void _initCacheManager() {
    _cacheManager = CacheManager(
      connectivityWrapper: widget.connectivityWrapper,
    );
    _cacheManager.init();
  }

  void _setupConnectivityListener() {
    widget.connectivityWrapper?.onStatusChange.listen((status) {
      setState(() {
        _currentConnectionStatus = status;
      });

      // Auto-retry when connection is restored
      if (status == ConnectionStatus.restored) {
        _retry();
      }
    });
  }

  void _loadData() {
    final cacheKey = widget.k ?? _generateKey();

    // FIX: Properly handle the future assignment
    _future = _cacheManager
        .getOrFetch(
          cacheKey,
          widget.future, // Pass the future function directly
          policy: widget.cachePolicy,
          onRetry: widget.onRetry,
        )
        .then((data) {
          _isFromCache = true; // Data came from cache
          return data as T; // FIX: Cast to the correct type
        })
        .catchError((error) {
          _isFromCache = false;
          throw error;
        });
  }

  String _generateKey() {
    return '${widget.future.hashCode}-${widget.cachePolicy.hashCode}';
  }

  void _retry() {
    setState(() {
      _isFromCache = false;
      _loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return _buildContent(snapshot.data as T);
        } else if (snapshot.hasError) {
          return _buildError(snapshot.error!);
        } else {
          return _buildLoading();
        }
      },
    );
  }

  Widget _buildContent(T data) {
    final content = widget.builder(data, _isFromCache);

    if (!_isFromCache || !widget.showOfflineIndicator) {
      return content;
    }

    return Column(
      children: [
        _buildOfflineIndicator(),
        Expanded(child: content), // FIX: Wrap content in Expanded
      ],
    );
  }

  Widget _buildError(Object error) {
    if (widget.error != null) {
      return widget.error!(error, _retry, _currentConnectionStatus);
    }

    return _DefaultErrorView(
      error: error,
      onRetry: _retry,
      connectionStatus: _currentConnectionStatus,
    );
  }

  Widget _buildLoading() {
    return widget.loading ?? const Center(child: CircularProgressIndicator());
  }

  Widget _buildOfflineIndicator() {
    return Container(
      padding: const EdgeInsets.all(8),
      color: Colors.orange[100],
      child: Row(
        children: [
          const Icon(Icons.wifi_off, size: 16),
          const SizedBox(width: 8),
          const Text('Showing cached data'),
          const Spacer(),
          if (_currentConnectionStatus == ConnectionStatus.disconnected)
            TextButton(onPressed: _retry, child: const Text('Retry')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _cacheManager.dispose();
    super.dispose();
  }
}

class _DefaultErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  final ConnectionStatus? connectionStatus;

  const _DefaultErrorView({
    required this.error,
    required this.onRetry,
    this.connectionStatus,
  });

  @override
  Widget build(BuildContext context) {
   return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min, // FIX: Prevent infinite height
          children: [
            if (connectionStatus == ConnectionStatus.disconnected)
              const Icon(Icons.wifi_off, size: 48, color: Colors.orange),
            if (connectionStatus == ConnectionStatus.unstable)
              const Icon(Icons.network_check, size: 48, color: Colors.orange),
            const SizedBox(height: 16),
            Text(
              connectionStatus == ConnectionStatus.disconnected
                  ? 'No internet connection'
                  : 'Error: $error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (connectionStatus == ConnectionStatus.disconnected)
              const Text('Please check your connection and try again'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
