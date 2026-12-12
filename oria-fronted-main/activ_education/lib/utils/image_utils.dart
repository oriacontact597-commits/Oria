import '../services/base_service.dart';

String? resolveImageUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  final fileName = url.split('/').last;
  if (url.contains(':9000/') || url.contains('minio:')) {
    final baseUrl = BaseService.apiBaseUrl;
    return '$baseUrl/files/download/IMAGE/$fileName';
  }
  return url;
}
