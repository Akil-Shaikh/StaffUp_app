import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import '../../utils/date_utils.dart' as du;
import '../candidate/application_detail_screen.dart';
import '../recruiter/application_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _api = ApiService();
  List<dynamic> _notifications = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await _api.getNotifications();
      if (mounted) setState(() { _notifications = data['notifications'] ?? []; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _markAllRead() async {
    try {
      await _api.markAllNotificationsRead();
      _load();
    } catch (_) {}
  }

  Future<void> _delete(String id) async {
    try {
      await _api.deleteNotification(id);
      setState(() => _notifications.removeWhere((n) => n['_id'] == id));
    } catch (_) {}
  }

  IconData _icon(String? type) => switch (type) {
    'application_received' => Icons.person_add,
    'status_changed' => Icons.sync_alt,
    'interview_scheduled' => Icons.event,
    'interview_rescheduled' => Icons.edit_calendar,
    'slot_selected' => Icons.check_circle_outline,
    'job_closed' => Icons.cancel_outlined,
    _ => Icons.notifications_outlined,
  };

  Color _iconColor(String? type) => switch (type) {
    'application_received' => Colors.blue,
    'status_changed' => Colors.orange,
    'interview_scheduled' => Colors.purple,
    'interview_rescheduled' => Colors.deepPurple,
    'slot_selected' => Colors.green,
    'job_closed' => Colors.red,
    _ => Colors.grey,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        elevation: 0,
        actions: [
          if (_notifications.isNotEmpty)
            TextButton(onPressed: _markAllRead, child: const Text('Mark all read')),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.wifi_off, size: 50, color: Colors.red),
                  const SizedBox(height: 12),
                  ElevatedButton(onPressed: _load, child: const Text('Retry')),
                ]))
              : _notifications.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.notifications_off_outlined, size: 60, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text('No notifications yet', style: TextStyle(color: Colors.grey[500])),
                    ]))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final n = _notifications[i];
                          final isRead = n['read'] == true;
                          return Dismissible(
                            key: Key(n['_id']),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red, alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) => _delete(n['_id']),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _iconColor(n['type']).withValues(alpha: 0.12),
                                child: Icon(_icon(n['type']), color: _iconColor(n['type']), size: 20),
                              ),
                              title: Text(n['title'] ?? '',
                                style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold, fontSize: 14)),
                              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                if (n['body'] != null)
                                  Text(n['body'], style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                                const SizedBox(height: 2),
                                Text(du.timeAgo(n['createdAt']), style: TextStyle(color: Colors.grey[400], fontSize: 11)),
                              ]),
                              tileColor: isRead ? null : Theme.of(context).primaryColor.withValues(alpha: 0.04),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              onTap: () async {
                                if (n['relatedId'] != null) {
                                  final prefs = await SharedPreferences.getInstance();
                                  final role = prefs.getString('role');
                                  if (!context.mounted) return;
                                  
                                  if (role == 'recruiter') {
                                    Navigator.push(context, MaterialPageRoute(
                                      builder: (_) => RecruiterApplicationDetailScreen(applicationId: n['relatedId']),
                                    )).then((_) => _load());
                                  } else {
                                    Navigator.push(context, MaterialPageRoute(
                                      builder: (_) => CandidateApplicationDetailScreen(applicationId: n['relatedId']),
                                    )).then((_) => _load());
                                  }
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
