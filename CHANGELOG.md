## [1.0.0]
### Smart Network Integration
- **Auto-retry on reconnection**: Failed requests automatically retry when network is restored
- **Offline-first caching**: Aggressive caching when offline, smart revalidation when online
- **Connection-aware UI**: Show different UI based on network status and data source

### Advanced Caching Strategies
- **Stale-while-revalidate**: Show cached data immediately, fetch fresh in background
- **Connection-based expiry**: Different cache durations for online vs offline
- **Prefetching**: Automatically refresh data when connection quality improves


## [1.0.1]
- **Fixed some bugs