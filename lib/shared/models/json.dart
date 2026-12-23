/// Tolerant JSON readers: backend data is validated, never trusted blindly.
typedef Json = Map<String, dynamic>;

Json asJson(Object? v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Json> asJsonList(Object? v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];
String str(Object? v, [String fallback = '']) => v == null ? fallback : v.toString();
String? strOrNull(Object? v) => v == null || (v is String && v.isEmpty) ? null : v.toString();
int integer(Object? v, [int fallback = 0]) => v is num ? v.toInt() : int.tryParse(str(v)) ?? fallback;
int? intOrNull(Object? v) => v is num ? v.toInt() : int.tryParse(str(v));
double dbl(Object? v, [double fallback = 0]) => v is num ? v.toDouble() : double.tryParse(str(v)) ?? fallback;
bool boolean(Object? v, [bool fallback = false]) => v is bool ? v : fallback;
DateTime? date(Object? v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
List<String> strList(Object? v) => v is List ? v.map((e) => e.toString()).toList() : const [];

/// Paged payload `{items, page, pageSize, total, hasMore}`.
class Paged<T> {
  const Paged({required this.items, required this.page, required this.total, required this.hasMore});
  final List<T> items;
  final int page;
  final int total;
  final bool hasMore;

  factory Paged.fromJson(Object? raw, T Function(Json) map) {
    final j = asJson(raw);
    final items = asJsonList(j['items']).map(map).toList();
    final page = integer(j['page'], 1);
    final total = integer(j['total'], items.length);
    final pageSize = integer(j['pageSize'], items.length);
    return Paged(items: items, page: page, total: total, hasMore: j['hasMore'] is bool ? j['hasMore'] as bool : page * pageSize < total);
  }
}
