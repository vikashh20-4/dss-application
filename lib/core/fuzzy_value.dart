/// Reads the first matching key from a loose property map (case-insensitive,
/// with a "contains" fallback) — the same forgiving lookup the DSS portal uses,
/// because station files name their fields in many different ways.
/// Returns '' when nothing matches.
String fuzzyValue(Map<String, dynamic> props, List<String> keys) {
  // exact
  for (final k in keys) {
    final v = props[k];
    if (v != null && v.toString().trim().isNotEmpty) return v.toString();
  }
  // case-insensitive
  final lowerMap = <String, dynamic>{
    for (final e in props.entries) e.key.toLowerCase(): e.value,
  };
  for (final k in keys) {
    final v = lowerMap[k.toLowerCase()];
    if (v != null && v.toString().trim().isNotEmpty) return v.toString();
  }
  // key contains the name
  for (final k in keys) {
    final lk = k.toLowerCase();
    for (final e in lowerMap.entries) {
      if (e.key.contains(lk) &&
          e.value != null &&
          e.value.toString().trim().isNotEmpty) {
        return e.value.toString();
      }
    }
  }
  return '';
}
