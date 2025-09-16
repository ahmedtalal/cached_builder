import 'package:hive/hive.dart';

class PersistentStorage {
  static Future<void> init()  async {
     Hive.box( 'cached_builder' );
  }

  Future<void> store(String key, dynamic data, {Duration? expiry}) async {
    final box = await Hive.openBox('cached_builder');
    await box.put(key, {
      'data': data,
      'expiry': expiry != null ? DateTime.now().add(expiry).millisecondsSinceEpoch : null,
    });
  }

  Future<dynamic> retrieve(String key) async {
    final box = await Hive.openBox('cached_builder');
    final item = box.get(key);
    
    if (item == null) return null;
    
    final expiry = item['expiry'] != null 
        ? DateTime.fromMillisecondsSinceEpoch(item['expiry']) 
        : null;
    
    if (expiry != null && DateTime.now().isAfter(expiry)) {
      await box.delete(key);
      return null;
    }

    return item['data'];
  }

  Future<void> invalidate(String key) async {
    final box = await Hive.openBox('cached_builder');
    await box.delete(key);
  }

  Future<void> clear() async {
    final box = await Hive.openBox('cached_builder');
    await box.clear();
  }
}