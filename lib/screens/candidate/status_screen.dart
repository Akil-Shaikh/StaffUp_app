import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../services/seen_tracker.dart';
import '../../utils/date_utils.dart' as du;
import 'application_detail_screen.dart';

// Status → color mapping
Color _statusColor(String? status) {
  switch (status) {
    case 'Interviewing': return Colors.blue.shade100;
    case 'Present': return Colors.teal.shade100;
    case 'Shortlisted': return Colors.orange.shade100;
    case 'Hired': return Colors.green.shade100;
    case 'Dropped': return Colors.red.shade100;
    default: return Colors.grey.shade200;
  }
}

Color _statusTextColor(String? status) {
  switch (status) {
    case 'Interviewing': return Colors.blue.shade700;
    case 'Present': return Colors.teal.shade700;
    case 'Shortlisted': return Colors.orange.shade700;
    case 'Hired': return Colors.green.shade700;
    case 'Dropped': return Colors.red.shade700;
    default: return Colors.grey.shade700;
  }
}

class CandidateStatusScreen extends StatefulWidget {
  const CandidateStatusScreen({super.key});
  @override
  State<CandidateStatusScreen> createState() => _CandidateStatusScreenState();
}

class _CandidateStatusScreenState extends State<CandidateStatusScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _applications = [];
  bool _isLoading = true;
  String? _error;
  String _statusFilter = 'All';
  String _searchQuery = '';

  static const _statuses = ['All', 'Pending', 'Interviewing', 'Present', 'Shortlisted', 'Hired', 'Dropped'];

  List<dynamic> get _filtered {
    var list = _applications;
    if (_statusFilter != 'All') {
      list = list.where((a) => a['status'] == _statusFilter).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((a) {
        final vacancy = a['vacancyId'] is Map ? a['vacancyId'] : <String, dynamic>{};
        final title = (vacancy['title'] ?? '').toString().toLowerCase();
        final owner = vacancy['owner'];
        final company = (owner is Map && owner['meta'] is Map) ? (owner['meta']['company'] ?? '').toString().toLowerCase() : '';
        return title.contains(q) || company.contains(q);
      }).toList();
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    _fetchApplications();
  }

  Future<void> _fetchApplications() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final apps = await _apiService.getApplications();
      if (mounted) setState(() { _applications = apps; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 20),
            Text(
              "No applications yet",
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              "Start applying to jobs from the discover feed and track your progress here.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/candidate/discover', (route) => false),
              icon: const Icon(Icons.search),
              label: const Text('Browse Jobs'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off, size: 80, color: Colors.red[200]),
            const SizedBox(height: 20),
            Text('Could not load applications',
                style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[500], fontSize: 14)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _fetchApplications,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Applications')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : _applications.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      onRefresh: _fetchApplications,
                      child: Column(children: [
                        // Search bar
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: TextField(
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText: 'Search by job title or company...',
                              prefixIcon: const Icon(Icons.search, size: 20),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              filled: true, fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                            ),
                          ),
                        ),
                        // Status chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Row(children: _statuses.map((s) {
                            final active = _statusFilter == s;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(s, style: TextStyle(fontSize: 12, fontWeight: active ? FontWeight.w600 : FontWeight.normal, color: active ? Colors.white : Colors.grey[700])),
                                selected: active,
                                onSelected: (_) => setState(() => _statusFilter = s),
                                selectedColor: Theme.of(context).primaryColor,
                                backgroundColor: Colors.grey.shade100,
                                showCheckmark: false,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              ),
                            );
                          }).toList()),
                        ),
                        // List
                        Expanded(child: _filtered.isEmpty
                          ? Center(child: Text('No applications match your filter', style: TextStyle(color: Colors.grey[500])))
                          : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filtered.length,
                        itemBuilder: (context, index) {
                          final app = _filtered[index];
                          final vacancy = app['vacancyId'] is Map ? app['vacancyId'] : <String, dynamic>{};
                          final title = vacancy['title'] ?? 'Unknown Position';
                          
                          // Handle varying levels of population securely (just ID string vs populated map)
                          final owner = vacancy['owner'];
                          final company = (owner is Map && owner['meta'] is Map)
                              ? owner['meta']['company'] ?? 'Unknown Company'
                              : 'Unknown Company';
                              
                          final status = app['status'] as String?;
                          final jobRemoved = app['jobRemoved'] == true;
                          final jobRemovedMsg = app['jobRemovedMessage'] as String?;

                          final isBlocked = (app['vacancyId'] != null && app['vacancyId']['isBlocked'] == true) || app['jobRemoved'] == true;
                          final appId = app['_id']; // Assuming appId is available

                          return Card(
                            margin: const EdgeInsets.only(bottom: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isBlocked 
                                    ? Colors.red.shade200 
                                    : Theme.of(context).dividerColor.withValues(alpha: 0.5)
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                SeenTracker.markSeen(app['_id'] ?? '', app['updatedAt']);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CandidateApplicationDetailScreen(applicationId: appId),
                                  ),
                                ).then((_) => _fetchApplications());
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    Row(children: [
                                      Expanded(
                                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                          Row(children: [
                                            Expanded(
                                              child: Text(title, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                                            ),
                                            // Status Badge for New Updates
                                            ValueListenableBuilder<bool>(
                                              valueListenable: SeenTracker.isSeen(app['_id'] ?? '', app['updatedAt']),
                                              builder: (ctx, seen, _) {
                                                if (!seen) {
                                                  return Container(
                                                    margin: const EdgeInsets.only(left: 6),
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.blue.shade50,
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(color: Colors.blue.shade200),
                                                    ),
                                                    child: Text('Updated', style: TextStyle(color: Colors.blue.shade700, fontSize: 9, fontWeight: FontWeight.w600)),
                                                  );
                                                }
                                                return const SizedBox.shrink();
                                              },
                                            ),
                                            // Job Updated Badge
                                            if (vacancy['updatedAt'] != null && app['createdAt'] != null)
                                              (() {
                                                try {
                                                  final vu = DateTime.parse(vacancy['updatedAt'].toString());
                                                  final ac = DateTime.parse(app['createdAt'].toString());
                                                  if (vu.difference(ac).inMinutes > 1) {
                                                    return Container(
                                                      margin: const EdgeInsets.only(left: 6),
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.amber.shade50,
                                                        borderRadius: BorderRadius.circular(6),
                                                        border: Border.all(color: Colors.amber.shade200),
                                                      ),
                                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                                        Icon(Icons.auto_awesome, size: 10, color: Colors.amber.shade700),
                                                        const SizedBox(width: 2),
                                                        Text('Job Updated', style: TextStyle(color: Colors.amber.shade700, fontSize: 9, fontWeight: FontWeight.w800)),
                                                      ]),
                                                    );
                                                  }
                                                } catch (_) {}
                                                return const SizedBox.shrink();
                                              })(),
                                          ]),
                                          const SizedBox(height: 3),
                                          Row(children: [
                                            Expanded(child: Text(company, style: TextStyle(color: Colors.grey[600], fontSize: 13))),
                                          ]),
                                          const SizedBox(height: 4),
                                          Row(children: [
                                            Icon(Icons.description_outlined, size: 12, color: Colors.grey[400]),
                                            const SizedBox(width: 4),
                                            Text('${vacancy['totalApplications'] ?? (app['totalApplications'] ?? 0)} applied',
                                              style: TextStyle(color: Colors.grey[400], fontSize: 11, fontWeight: FontWeight.w600)),
                                            const SizedBox(width: 10),
                                            Icon(Icons.access_time, size: 12, color: Colors.grey[400]),
                                            const SizedBox(width: 4),
                                            Text(du.timeAgo(app['createdAt']), style: TextStyle(color: Colors.grey[400], fontSize: 11)),
                                          ]),
                                        ]),
                                      ),
                                      const SizedBox(width: 12),
                                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: _statusColor(status),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            status ?? 'Pending',
                                            style: TextStyle(
                                              color: _statusTextColor(status),
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        if (status == 'Interviewing' && !jobRemoved) ...[  
                                          const SizedBox(height: 4),
                                          Text('Tap to select slot →', style: TextStyle(color: Colors.blue[400], fontSize: 11)),
                                        ],
                                      ]),
                                    ]),
                                    if (jobRemoved) ...[
                                      const SizedBox(height: 10),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade50,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.red.shade200),
                                        ),
                                        child: Row(children: [
                                          Icon(Icons.info_outline, size: 16, color: Colors.red.shade400),
                                          const SizedBox(width: 8),
                                          Expanded(child: Text(
                                            jobRemovedMsg ?? 'This job post has been closed by the recruiter.',
                                            style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                                          )),
                                        ]),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      )),
                      ]),
                    ),
    );
  }
}
