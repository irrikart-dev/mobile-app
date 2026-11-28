import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'catalog_data.dart';

/// The raw catalogue lists as the API returns them.
typedef CatalogRaw = ({List<dynamic> categories, List<dynamic> products});

/// The last good live catalogue, on disk, so the app opens instantly with
/// real products instead of a shimmer while the network warms up. Always
/// revalidated in the background; never used as proof of price or stock
/// (the server re-checks both at add-to-cart and checkout).
abstract final class CatalogCache {
  static const _file = 'catalog_cache_v1.json';

  static Future<File> _path() async =>
      File('${(await getApplicationSupportDirectory()).path}/$_file');

  static Future<CatalogData?> read() async {
    try {
      final file = await _path();
      if (!file.existsSync()) return null;
      final json =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final raw = (
        categories: json['categories'] as List,
        products: json['products'] as List,
      );
      if (raw.products.isEmpty) return null;
      return CatalogData.fromRaw(raw, CatalogSource.api);
    } catch (error) {
      debugPrint('IrriKart: catalogue cache unreadable ($error)');
      return null;
    }
  }

  static Future<void> write(CatalogRaw raw) async {
    try {
      final file = await _path();
      await file.writeAsString(
        jsonEncode({
          'savedAt': DateTime.now().toIso8601String(),
          'categories': raw.categories,
          'products': raw.products,
        }),
      );
    } catch (error) {
      debugPrint('IrriKart: catalogue cache not saved ($error)');
    }
  }
}
