import '../app_config.dart';

String get serverOrigin {
  final uri = Uri.parse(AppConfig.apiBaseUrl);
  // Loại bỏ /api nếu có
  final path = uri.path.endsWith('/api') ? uri.path.substring(0, uri.path.length - 4) : uri.path;
  final fixed = uri.replace(path: path);
  return '${fixed.scheme}://${fixed.host}${fixed.hasPort ? ':${fixed.port}' : ''}';
}

String buildImageUrl(String? relative) {
  if (relative == null || relative.isEmpty) return '';
  if (relative.startsWith('http')) return relative;
  if (!relative.startsWith('/')) relative = '/$relative';
  return '$serverOrigin$relative';
} 