import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../services/seen_tracker.dart';
import '../../utils/date_utils.dart' as du;
import 'application_detail_screen.dart';
import 'edit_job_screen.dart';

class RecruiterJobDetailScreen extends StatefulWidget {
  final String jobId;
  const RecruiterJobDetailScreen({super.key, required this.jobId});
  @override
  State<RecruiterJobDetailScreen> createState() => _RecruiterJobDetailScreenState();
}

class _RecruiterJobDetailScreenState extends State<RecruiterJobDetailScreen>
    with SingleTickerProviderStateMixin {
  final _api = ApiService();
  Map<String, dynamic>? _job;
  List<dynamic> _allApplicants = [];
  bool _isLoading = true;
  String? _error;
  late TabController _tabs;

  // Filter state
  String _filterStatus = 'All';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        _api.getRecruiterJobDetail(widget.jobId),
        _api.getJobApplications(widget.jobId),
      ]);
      if (mounted) {
        setState(() {
          _job = results[0];
          final apps = results[1];
          // Merge recent and hired for unified pipeline management like React
          _allApplicants = [
            ...(apps['recent'] ?? []),
            ...(apps['hired'] ?? []),
          ];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  List<dynamic> get _filteredApplicants {
    return _allApplicants.where((a) {
      final q = _searchCtrl.text.toLowerCase();
      if (q.isNotEmpty) {
        final applicant = a['applicantId'] is Map ? a['applicantId'] : {};
        final name = (applicant['name'] ?? '').toString().toLowerCase();
        final email = (applicant['email'] ?? '').toString().toLowerCase();
        if (!name.contains(q) && !email.contains(q)) return false;
      }

      if (_filterStatus != 'All') {
        if (_filterStatus == 'Interviewing') {
          return ['Interviewing', 'Present'].contains(a['status']);
        }
        return a['status'] == _filterStatus;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) return Scaffold(body: _buildError());

    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(primary, isDark),
          SliverToBoxAdapter(
            child: Column(children: [
              _buildTabs(primary),
              AnimatedBuilder(
                animation: _tabs,
                builder: (ctx, _) {
                  if (_tabs.index == 0) return _buildPipelineTab(primary);
                  return _buildDetailsTab();
                },
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(Color primary, bool isDark) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primary, primary.withValues(alpha: 0.8)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -50, top: -50,
                child: CircleAvatar(radius: 100, backgroundColor: Colors.white.withValues(alpha: 0.1)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('Candidate Pipeline',
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Evaluate and manage the talent funnel for this role',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        IconButton(icon: const Icon(Icons.edit, color: Colors.white), onPressed: _editJob),
      ],
    );
  }

  Widget _buildTabs(Color primary) {
    return Container(
      color: Theme.of(context).cardColor,
      child: TabBar(
        controller: _tabs,
        labelColor: primary,
        unselectedLabelColor: Colors.grey,
        indicatorColor: primary,
        indicatorSize: TabBarIndicatorSize.label,
        tabs: const [
          Tab(text: 'Applicants Pipeline'),
          Tab(text: 'Job Details'),
        ],
      ),
    );
  }

  Widget _buildPipelineTab(Color primary) {
    return Column(children: [
      if (_job?['isBlocked'] == true) _buildBlockedBanner(),
      _buildStatsGrid(primary),
      _buildSearchBar(),
      _buildFilterChips(),
      _buildApplicantList(),
    ]);
  }

  Widget _buildBlockedBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        const Icon(Icons.block_flipped, color: Colors.red, size: 32),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('VACANCY BLOCKED', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.red)),
          const SizedBox(height: 4),
          const Text('This job post has been restricted by administrators. You cannot take further actions until it is unblocked.',
            style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600, height: 1.4)),
        ])),
      ]),
    );
  }

  Widget _buildStatsGrid(Color primary) {
    final stats = {
      'total': _allApplicants.length,
      'interviewing': _allApplicants.where((a) => ['Interviewing', 'Present'].contains(a['status'])).length,
      'shortlisted': _allApplicants.where((a) => a['status'] == 'Shortlisted').length,
      'hired': _allApplicants.where((a) => a['status'] == 'Hired').length,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
        children: [
          _statCard('Total Applied', stats['total'].toString(), Icons.people_outline, Colors.blue),
          _statCard('Interviewing', stats['interviewing'].toString(), Icons.event_note, Colors.orange),
          _statCard('Shortlisted', stats['shortlisted'].toString(), Icons.bookmark_outline, Colors.purple),
          _statCard('Hired', stats['hired'].toString(), Icons.check_circle_outline, Colors.green),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.1)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Search candidates...',
          prefixIcon: const Icon(Icons.search, size: 20),
          filled: true,
          fillColor: Theme.of(context).cardColor,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final statuses = ['All', 'Pending', 'Interviewing', 'Shortlisted', 'Hired', 'Dropped'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: statuses.map((s) {
          final isSelected = _filterStatus == s;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(s, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
              selected: isSelected,
              onSelected: (val) => setState(() => _filterStatus = val ? s : 'All'),
              selectedColor: Colors.black,
              labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey),
              backgroundColor: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              side: BorderSide(color: isSelected ? Colors.black : Colors.grey.withValues(alpha: 0.2)),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildApplicantList() {
    final apps = _filteredApplicants;
    if (apps.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(child: Text('No applicants found', style: TextStyle(color: Colors.grey[400]))),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: apps.length,
      itemBuilder: (_, i) => _applicantCard(apps[i]),
    );
  }

  Widget _applicantCard(Map<String, dynamic> app) {
    final applicant = app['applicantId'] is Map ? app['applicantId'] as Map<String, dynamic> : {};
    final name = applicant['name'] ?? 'Unknown';
    final status = app['status'] as String? ?? 'Pending';
    
    Color statusColor = switch (status) {
      'Hired' => Colors.green,
      'Dropped' => Colors.red,
      'Shortlisted' => Colors.purple,
      'Interviewing' || 'Present' => Colors.orange,
      _ => Colors.indigo,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: IntrinsicHeight(
          child: Row(children: [
            Container(width: 5, color: statusColor),
            Expanded(
              child: ListTile(
                onTap: () => _viewApplication(app),
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: statusColor.withValues(alpha: 0.1),
                  child: Text(name[0], style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
                ),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(applicant['email'] ?? '', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  const SizedBox(height: 4),
                  Text('Applied ${du.timeAgo(app['createdAt'])}', style: TextStyle(fontSize: 10, color: Colors.grey[400])),
                ]),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(status == 'Present' ? 'Interview' : status, 
                        style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                    ),
                    const SizedBox(height: 8),
                    const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildDetailsTab() {
    final job = _job!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _infoSection('Description', job['description'] ?? 'No description provided.', Icons.description_outlined, Colors.indigo),
        const SizedBox(height: 16),
        _infoSection('Requirements', job['requirements'] ?? 'No requirements specified.', Icons.rule_outlined, Colors.orange),
        const SizedBox(height: 16),
        _infoGrid(job),
        const SizedBox(height: 40),
      ]),
    );
  }

  Widget _infoSection(String title, String content, IconData icon, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.1)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(title.toUpperCase(), style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w900, color: color)),
        ]),
        const SizedBox(height: 12),
        Text(content, style: TextStyle(color: Colors.grey[600], height: 1.5)),
      ]),
    );
  }

  Widget _infoGrid(Map<String, dynamic> job) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: Column(children: [
        _infoRow('Location', job['location'] ?? 'Not specified', Icons.location_on_outlined),
        const Divider(height: 24),
        _infoRow('Salary', '₹${job['salary']?.toString() ?? "NDA"}', Icons.currency_rupee),
        const Divider(height: 24),
        _infoRow('Department', job['dept'] ?? 'General', Icons.business_outlined),
        const Divider(height: 24),
        _infoRow('Slots', '${job['slots']?['filled']} / ${job['slots']?['total']}', Icons.group_outlined),
      ]),
    );
  }

  Widget _infoRow(String label, String value, IconData icon) {
    return Row(children: [
      Icon(icon, size: 18, color: Colors.grey),
      const SizedBox(width: 12),
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      const Spacer(),
      Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
    ]);
  }

  void _viewApplication(Map<String, dynamic> app) {
    SeenTracker.markSeen(app['_id'] ?? '', app['updatedAt']);
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => RecruiterApplicationDetailScreen(applicationId: app['_id']),
    )).then((refreshed) { if (refreshed == true) _load(); });
  }

  void _editJob() async {
    if (_job == null) return;
    final refreshed = await Navigator.push(context, MaterialPageRoute(
      builder: (_) => RecruiterEditJobScreen(job: _job!),
    ));
    if (refreshed == true) _load();
  }

  Widget _buildError() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline, size: 60, color: Colors.red),
      const SizedBox(height: 16),
      Text(_error ?? 'An error occurred'),
      const SizedBox(height: 12),
      ElevatedButton(onPressed: _load, child: const Text('Retry')),
    ]));
  }
}

