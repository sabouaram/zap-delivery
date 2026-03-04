class TimeUtils {
  static String timeAgo(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.isEmpty) {
      return 'Unknown';
    }

    try {
      final dateTime = DateTime.parse(isoTimestamp);

      final now = DateTime.now().toUtc();

      final difference = now.difference(dateTime);

      if (difference.inSeconds < 60) {
        return '${difference.inSeconds}s';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h';
      } else if (difference.inDays < 365) {
        return '${difference.inDays}d';
      } else {
        final years = (difference.inDays / 365).floor();
        return '${years}y';
      }
    } catch (e) {
      return 'Unknown';
    }
  }

  static String formatDateTime(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.isEmpty) {
      return 'Unknown';
    }

    try {
      final dateTime = DateTime.parse(isoTimestamp).toLocal();

      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];

      final hour = dateTime.hour > 12 ? dateTime.hour - 12 : dateTime.hour;
      final period = dateTime.hour >= 12 ? 'PM' : 'AM';

      return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year} at ${hour}:${dateTime.minute.toString().padLeft(2, '0')} $period';
    } catch (e) {
      return 'Unknown';
    }
  }
}
