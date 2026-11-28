/// Small number/text formatting helpers (no extra packages needed).
class Format {
  /// 223800000 -> "223,800,000"
  static String grouped(num value) {
    final negative = value < 0;
    final digits = value.abs().round().toString();
    final buffer = StringBuffer(negative ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// 223800000 -> "223.8M", 1300 -> "1.3K", 950 -> "950"
  static String compact(num value) {
    const units = [(1e12, 'T'), (1e9, 'B'), (1e6, 'M'), (1e3, 'K')];
    for (final (size, suffix) in units) {
      if (value.abs() >= size) {
        final scaled = value / size;
        final text = scaled >= 100
            ? scaled.round().toString()
            : scaled.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
        return '$text$suffix';
      }
    }
    return value.round().toString();
  }

  /// "2 hours ago", "just now", ...
  static String timeAgo(DateTime time, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(time);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return _plural(diff.inMinutes, 'minute');
    if (diff.inDays < 1) return _plural(diff.inHours, 'hour');
    return _plural(diff.inDays, 'day');
  }

  static String _plural(int n, String unit) =>
      '$n $unit${n == 1 ? '' : 's'} ago';
}
