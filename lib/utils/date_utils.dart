// Shared date formatting utilities for StaffUp

String timeAgo(dynamic raw) {
  if (raw == null) return '';
  try {
    final dt = DateTime.parse(raw.toString()).toLocal();
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  } catch (_) {
    return '';
  }
}

String formatDate(dynamic raw) {
  if (raw == null) return '';
  try {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const dayNames = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    final dt = DateTime.parse(raw.toString()).toLocal();
    final d = dayNames[dt.weekday - 1];
    final m = months[dt.month - 1];
    return '$d, ${dt.day} $m ${dt.year}';
  } catch (_) {
    return raw.toString();
  }
}
