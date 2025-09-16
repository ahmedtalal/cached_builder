import 'package:flutter/material.dart';
import 'package:connectivity_plus_wrapper/connectivity_plus_wrapper.dart';
import './cache_manager.dart';
import './cache_policy.dart';

class CachedBuilder<T> extends StatefulWidget {
  final Future<T> Function() future;
  final Widget Function(T data, bool isFromCache) builder;
  final Widget? loading;
  final Widget Function(Object error, VoidCallback retry, ConnectionStatus? connectionStatus)? error;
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
  }) : k = null;

  @override
  State<CachedBuilder<T>> createState() => _CachedBuilderState<T>();
}

class _CachedBuilderState<T> extends State<CachedBuilder<T>> {
   CacheManager _cacheManager = CacheManager();
  late Future<T> _future;
  bool _isFromCache = false;
  ConnectionStatus? _currentConnectionStatus;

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

  Future<void> _loadData() async {
    final cacheKey = widget.k ?? _generateKey();
    
    _future = await _cacheManager.getOrFetch(
      cacheKey,
      widget.future,
      policy: widget.cachePolicy,
      onRetry: widget.onRetry,
    ).then((data) {
      _isFromCache = true; // Data came from cache
      return data;
    }).catchError((error) {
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
          return Column(
            children: [
              if (_isFromCache && widget.showOfflineIndicator)
                _buildOfflineIndicator(),
              widget.builder(snapshot.data as T, _isFromCache),
            ],
          );
        } else if (snapshot.hasError) {
          if (widget.error != null) {
            return widget.error!(snapshot.error!, _retry, _currentConnectionStatus);
          }
          return _DefaultErrorView(
            error: snapshot.error!,
            onRetry: _retry,
            connectionStatus: _currentConnectionStatus,
          );
        } else {
          return widget.loading ?? const Center(child: CircularProgressIndicator());
        }
      },
    );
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
            TextButton(
              onPressed: _retry,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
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
    );
  }
}