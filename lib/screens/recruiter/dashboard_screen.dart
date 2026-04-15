import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../utils/date_utils.dart' as du;
import 'job_detail_screen.dart';

class RecruiterDashboardScreen extends StatefulWidget {
  const RecruiterDashboardScreen({super.key});
  @override
  State<RecruiterDashboardScreen> createState() => _RecruiterDashboardScreenState();
}

class _RecruiterDashboardScreenState extends State<RecruiterDashboardScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _myJobs = [];
  bool _isLoading = true;
  String? _error;
  int _unreadNotifs = 0;
  bool _isVerified = true;

  @override
  void initState() {
    super.initState();
    _fetchMyJobs();
    _fetchUnread();
    _checkVerification();
  }

  Future<void> _checkVerification() async {
    try {
      final profile = await _apiService.getProfile();
      if (mounted) setState(() => _isVerified = profile['isVerified'] == true);
    } catch (_) {}
  }

  Future<void> _fetchUnread() async {
    try {
      final data = await _apiService.getNotifications();
      if (mounted) setState(() => _unreadNotifs = data['unreadCount'] ?? 0);
    } catch (_) {}
  }

  Future<void> _fetchMyJobs() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final jobs = await _apiService.getRecruiterJobs();
      if (mounted) setState(() { _myJobs = jobs; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  int get _totalApps => _myJobs.fold(0, (sum, j) => sum + (j['totalApplications'] as int? ?? 0));
  int get _totalUpdates => _myJobs.fold(0, (sum, j) => sum + (j['newUpdates'] as int? ?? 0));

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Dashboard', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 24)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Badge(
              label: _unreadNotifs > 0 ? Text('$_unreadNotifs', style: const TextStyle(fontSize: 10)) : null,
              isLabelVisible: _unreadNotifs > 0,
              child: const Icon(Icons.notifications_none_rounded, size: 28),
            ),
            onPressed: () => Navigator.pushNamed(context, '/notifications').then((_) => _fetchUnread()),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/recruiter/profile'),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: primary.withValues(alpha: 0.1),
                child: Icon(Icons.business_rounded, color: primary, size: 20),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : _buildMainContent(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/recruiter/job/create').then((_) => _fetchMyJobs()),
        backgroundColor: Theme.of(context).colorScheme.onSurface,
        icon: Icon(Icons.add_rounded, color: Theme.of(context).colorScheme.surface),
        label: Text('Post New Job', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.surface)),
      ),
    );
  }

  Widget _buildMainContent(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return RefreshIndicator(
      onRefresh: _fetchMyJobs,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   if (!_isVerified) _buildVerificationBanner(primary),
                  _buildSummaryCards(),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Your Active Listings', 
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.blueGrey.shade900)),
                      Text('${_myJobs.length} Positions', 
                        style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade500, fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          if (_myJobs.isEmpty)
            SliverToBoxAdapter(child: _buildEmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildJobCard(_myJobs[index]),
                  childCount: _myJobs.length,
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        _summaryCard('Active Jobs', '${_myJobs.length}', Icons.work_rounded, const Color(0xFF6366F1)),
        const SizedBox(width: 12),
        _summaryCard('Total Apps', '$_totalApps', Icons.people_alt_rounded, const Color(0xFF10B981)),
        const SizedBox(width: 12),
        _summaryCard('New', '$_totalUpdates', Icons.bolt_rounded, const Color(0xFFF59E0B)),
      ],
    );
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 16),
            Text(value, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 24, color: Colors.blueGrey.shade900)),
            const SizedBox(height: 4),
            Text(title, style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade500, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _buildJobCard(dynamic job) {
    final isClosed = job['isClosed'] == true;
    final isBlocked = job['isBlocked'] == true;
    final newUpdates = job['newUpdates'] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => RecruiterJobDetailScreen(jobId: job['_id'])),
          ).then((_) => _fetchMyJobs()),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        job['title'] ?? 'Role Title',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18, color: Theme.of(context).textTheme.titleLarge?.color),
                      ),
                    ),
                    if (isClosed)
                      _statusTag('Closed', Colors.pink)
                    else if (isBlocked)
                      _statusTag('Blocked', Colors.orange)
                    else
                      _statusTag('Active', Colors.green),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _iconLabel(Icons.location_on_rounded, job['location'] ?? 'Remote'),
                    const SizedBox(width: 16),
                    _iconLabel(Icons.group_rounded, '${job['slots']?['filled'] ?? 0}/${job['slots']?['total'] ?? 0} Hired'),
                  ],
                ),
                const SizedBox(height: 20),
                Divider(height: 1, color: Colors.blueGrey.shade50),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.people_outline_rounded, size: 18, color: Color(0xFF6366F1)),
                        const SizedBox(width: 8),
                        Text(
                          '${job['totalApplications'] ?? 0} Applications',
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.blueGrey.shade700),
                        ),
                      ],
                    ),
                    if (newUpdates > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.flash_on_rounded, size: 12, color: Colors.amber.shade800),
                            const SizedBox(width: 4),
                            Text(
                              '$newUpdates New',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.amber.shade800),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        du.timeAgo(job['createdAt']),
                        style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade400, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusTag(String label, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: color.shade100)),
      child: Text(label, style: GoogleFonts.plusJakartaSans(color: color.shade700, fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }

  Widget _iconLabel(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.blueGrey.shade400),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade500)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(48.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(color: Colors.blueGrey.shade50, shape: BoxShape.circle),
            child: Icon(Icons.add_business_rounded, size: 64, color: Colors.blueGrey.shade300),
          ),
          const SizedBox(height: 24),
          Text('No Job Postings', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.blueGrey.shade900)),
          const SizedBox(height: 8),
          Text(
            'Ready to find top talent?\nCreate your first job listing to get started.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade500, fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.pink),
          const SizedBox(height: 20),
          Text('Connectivity Issue', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 20)),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _fetchMyJobs, child: const Text('Retry Connection')),
        ],
      ),
    );
  }

  Widget _buildVerificationBanner(Color primary) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account Pending Verification', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: Colors.orange.shade900, fontSize: 14)),
                const SizedBox(height: 2),
                Text('You cannot post new jobs until an administrator has verified your company profile.', style: TextStyle(color: Colors.orange.shade800, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
