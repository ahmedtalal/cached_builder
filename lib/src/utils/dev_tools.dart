import 'package:flutter/material.dart';

class CacheDevTools extends StatelessWidget {
  final Map<String, dynamic> cacheInfo;

  const CacheDevTools({super.key, required this.cacheInfo});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Cache Debug Info', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Items in cache: ${cacheInfo['count']}'),
            Text('Memory usage: ${cacheInfo['memoryUsage']}'),
            if (cacheInfo['keys'] != null)
              ...(cacheInfo['keys'] as List<String>).map((key) => Text('- $key')),
          ],
        ),
      ),
    );
  }
}