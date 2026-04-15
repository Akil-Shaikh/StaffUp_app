import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _apiService = ApiService();
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _apiService.getAdminStats();
      if (mounted) setState(() { _stats = stats; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _stats == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Background Blobs
          Positioned(top: -50, right: -50, child: Container(width: 300, height: 300, decoration: BoxDecoration(color: primary.withValues(alpha: 0.05), shape: BoxShape.circle))),
          Positioned(bottom: -100, left: -100, child: Container(width: 400, height: 400, decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.03), shape: BoxShape.circle))),
          
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('System Overview', style: GoogleFonts.plusJakartaSans(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1)),
                          const Text('Real-time platform metrics', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                        ]),
                        IconButton(icon: const Icon(Icons.logout_rounded, color: Colors.grey), onPressed: () => Navigator.pushReplacementNamed(context, '/login')),
                      ]),
                      const SizedBox(height: 32),
                      if (_error != null) 
                        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)), child: Text('⚠️ $_error', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                      
                      _buildMainStats(context, primary),
                      const SizedBox(height: 32),
                      Text('System Navigation', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 16),
                      _buildQuickAction(context, 'Users Registry', 'Manage accounts and suspensions', Icons.people_outline, Colors.indigo, () => Navigator.pushNamed(context, '/admin/users')),
                      const SizedBox(height: 12),
                      _buildQuickAction(context, 'Vacancy Directory', 'Monitor global job listings', Icons.work_outline, Colors.green, () => Navigator.pushNamed(context, '/admin/jobs')),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainStats(BuildContext context, Color primary) {
    final s = _stats ?? {};
    final users = s['users'] ?? {};
    final jobs = s['jobs'] ?? {};
    final apps = s['applications'] ?? {};

    return Column(children: [
      _statCard(
        'Users', 
        users['total']?.toString() ?? '0', 
        'Recruiters: ${users['recruiters'] ?? 0} • Candidates: ${users['candidates'] ?? 0}',
        Icons.group_outlined, 
        Colors.indigo,
        () => Navigator.pushNamed(context, '/admin/users')
      ),
      const SizedBox(height: 16),
      _statCard(
        'Vacancies', 
        jobs['total']?.toString() ?? '0', 
        'Active: ${jobs['active'] ?? 0} • Managed Listings',
        Icons.work_outline, 
        Colors.green,
        () => Navigator.pushNamed(context, '/admin/jobs')
      ),
      const SizedBox(height: 16),
      _statCard(
        'Applications', 
        apps['total']?.toString() ?? '0', 
        'System-wide application volume',
        Icons.description_outlined, 
        Colors.purple,
        null
      ),
    ]);
  }

  Widget _statCard(String title, String value, String sub, IconData icon, Color color, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: color)),
            Text(title.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 1.2)),
          ]),
          const SizedBox(height: 24),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 48, fontWeight: FontWeight.w900, height: 1)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12)),
            child: Text(sub, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }

  Widget _buildQuickAction(BuildContext context, String title, String sub, IconData icon, Color color, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.1))),
      leading: Container(width: 48, height: 48, decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }
}
