import 'package:intl/intl.dart';

class TimeFmt {
  static String relative(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return '${d.inSeconds}s ago';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    if (d.inDays < 7) return '${d.inDays}d ago';
    return DateFormat('MMM d').format(t);
  }

  static String exact(DateTime t) =>
      DateFormat('MMM d • HH:mm').format(t.toLocal());
}
