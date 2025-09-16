import 'package:cached_builder/cached_builder.dart';
import 'package:connectivity_plus_wrapper/connectivity_plus_wrapper.dart';

class ConnectivityAwareCachePolicy extends CachePolicy {
  final bool aggressiveCachingWhenOffline;
  final bool prefetchWhenOnline;
  final Duration offlineExpiry;

  const ConnectivityAwareCachePolicy({
    super.expiry = const Duration(minutes: 1),
    super.maxItems = 100,
    super.staleWhileRevalidate = true,
    super.persistent = false,
    this.aggressiveCachingWhenOffline = true,
    this.prefetchWhenOnline = true,
    this.offlineExpiry = const Duration(minutes: 2),
  });

  Duration getEffectiveExpiry(ConnectionStatus? status) {
    if (aggressiveCachingWhenOffline && 
        status == ConnectionStatus.disconnected) {
      return offlineExpiry;
    }
    return expiry;
  }

  @override
  ConnectivityAwareCachePolicy copyWith({
    Duration? expiry,
    int? maxItems,
    bool? staleWhileRevalidate,
    bool? persistent,
    bool? aggressiveCachingWhenOffline,
    bool? prefetchWhenOnline,
    Duration? offlineExpiry,
  }) {
    return ConnectivityAwareCachePolicy(
      expiry: expiry ?? this.expiry,
      maxItems: maxItems ?? this.maxItems,
      staleWhileRevalidate: staleWhileRevalidate ?? this.staleWhileRevalidate,
      persistent: persistent ?? this.persistent,
      aggressiveCachingWhenOffline: aggressiveCachingWhenOffline ?? this.aggressiveCachingWhenOffline,
      prefetchWhenOnline: prefetchWhenOnline ?? this.prefetchWhenOnline,
      offlineExpiry: offlineExpiry ?? this.offlineExpiry,
    );
  }
}