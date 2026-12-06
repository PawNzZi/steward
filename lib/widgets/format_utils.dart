
String formatTime(DateTime t) {
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String formatClock(DateTime t) => formatTime(t);

String formatDue(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  final d = DateTime(t.year, t.month, t.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = d.difference(today).inDays;
  final prefix = diff == 0 ? '今天' : (diff == 1 ? '明天' : '${t.month}月${t.day}日');
  return '$prefix ${formatTime(t)}';
}

String formatRelative(DateTime t) {
  final now = DateTime.now();
  final diff = now.difference(t);
  if (diff.inMinutes < 1) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
  if (diff.inHours < 24) return '${diff.inHours} 小时前';
  if (diff.inDays < 7) return '${diff.inDays} 天前';
  return '${t.month}月${t.day}日';
}

String formatSize(int mb) {
  if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} GB';
  return '$mb MB';
}
