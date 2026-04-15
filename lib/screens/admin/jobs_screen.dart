import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../utils/date_utils.dart' as du;

class AdminJobsScreen extends StatefulWidget {
  const AdminJobsScreen({super.key});
  @override
  State<AdminJobsScreen> createState() => _AdminJobsScreenState();
}

class _AdminJobsScreenState extends State<AdminJobsScreen> {
  final _apiService = ApiService();
  List<dynamic> _jobs = [];
  bool _isLoading = true;
  String? _error;

  // Search and Filter State
  String _searchTerm = "";
  String _statusFilter = "All"; // All, Active, Closed, Blocked

  @override
  void initState() {
    super.initState();
    _fetchJobs();
  }

  Future<void> _fetchJobs() async {
    setState(() => _isLoading = true);
    try {
      final jobs = await _apiService.getAdminJobs();
      if (mounted) setState(() { _jobs = jobs; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  List<dynamic> get _filteredJobs {
    return _jobs.where((job) {
      final matchesSearch = (job['title'] ?? '').toString().toLowerCase().contains(_searchTerm.toLowerCase()) ||
          (job['owner']?['meta']?['company'] ?? '').toString().toLowerCase().contains(_searchTerm.toLowerCase());
      
      bool matchesStatus = true;
      if (_statusFilter == "Active") {
        matchesStatus = job['isClosed'] != true && job['isBlocked'] != true;
      } else if (_statusFilter == "Closed") {
        matchesStatus = job['isClosed'] == true && job['isBlocked'] != true;
      } else if (_statusFilter == "Blocked") {
        matchesStatus = job['isBlocked'] == true;
      }

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _toggleJobBlock(Map<String, dynamic> job) async {
    final isBlocked = job['isBlocked'] ?? false;
    
    if (!isBlocked) {
      final reason = await showDialog<String>(
        context: context,
        builder: (context) {
          final controller = TextEditingController();
          return AlertDialog(
            title: Text('Block Vacancy', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900)),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Reason for blocking (Optional)', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, controller.text),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                child: const Text('Block Listing'),
              ),
            ],
          );
        },
      );
      if (reason == null) return;
      
      try {
        await _apiService.blockJob(job['_id'], reason);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vacancy blocked')));
          _fetchJobs();
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
      }
    } else {
       try {
        await _apiService.unblockJob(job['_id']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vacancy unblocked')));
          _fetchJobs();
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    if (_isLoading && _jobs.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(primary),
          if (_error != null)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                child: Text('⚠️ $_error', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   _buildStatsHeader(primary),
                   const SizedBox(height: 24),
                   _buildFilters(primary),
                   const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          _buildJobsGrid(),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(Color primary) {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      backgroundColor: primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [primary, primary.withValues(alpha: 0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vacancy Directory', style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
              Text('Oversee all platform job postings', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
            ],
          ),
        ),
      ),
      actions: [IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _fetchJobs)],
    );
  }

  Widget _buildStatsHeader(Color primary) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.work_outline, color: Colors.green),
        ),
        const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('TOTAL LISTINGS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
          Text('${_jobs.length}', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w900)),
        ]),
      ]),
    );
  }

  Widget _buildFilters(Color primary) {
    return Column(children: [
      TextField(
        onChanged: (v) => setState(() => _searchTerm = v),
        decoration: InputDecoration(
          hintText: 'Search by job title or org...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
         Expanded(child: _buildStatusSelector()),
      ]),
    ]);
  }

  Widget _buildStatusSelector() {
    final statusMap = {"All": "All", "Active": "Active Vacancies", "Closed": "Closed by Recruiter", "Blocked": "Blocked by Admin"};
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _statusFilter,
          items: statusMap.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)))).toList(),
          onChanged: (v) => setState(() => _statusFilter = v!),
          isExpanded: true,
        ),
      ),
    );
  }

  Widget _buildJobsGrid() {
    final filtered = _filteredJobs;
    if (filtered.isEmpty) {
      return SliverFillRemaining(child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.work_off_outlined, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        Text('No vacancies found', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
      ])));
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((ctx, i) {
          final job = filtered[i];
          return _jobCard(job);
        }, childCount: filtered.length),
      ),
    );
  }

  Widget _jobCard(Map job) {
    final isBlocked = job['isBlocked'] == true;
    final isClosed = job['isClosed'] == true;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isBlocked ? Colors.red.withValues(alpha: 0.05) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: isBlocked ? Colors.red.withValues(alpha: 0.2) : Theme.of(context).dividerColor.withValues(alpha: 0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(job['title'] ?? 'Untitled Job', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w900))),
          _statusBadge(isBlocked, isClosed),
        ]),
        const SizedBox(height: 16),
        _infoRow('🏢', job['owner']?['meta']?['company'] ?? 'Unknown Org'),
        const SizedBox(height: 8),
        _infoRow('📍', job['location'] ?? 'Remote'),
        const SizedBox(height: 8),
        _infoRow('💰', '\$${(job['salary'] as int?)?.toLocaleString ?? "N/A"} annually'),
        const Divider(height: 32),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             Container(
               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
               decoration: BoxDecoration(color: Colors.indigo.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(8)),
               child: Text('${job['slots']?['filled'] ?? 0} / ${job['slots']?['total'] ?? 0} ROLES FILLED', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.indigo, letterSpacing: 0.5)),
             ),
             const SizedBox(height: 4),
             Text('Posted by ${job['owner']?['name'] ?? "Admin"} • ${du.formatDate(job['createdAt'])}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ]),
          _actionBtn(isBlocked, () => _toggleJobBlock(Map<String, dynamic>.from(job))),
        ]),
        if (isBlocked && job['blockReason'] != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.02), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withValues(alpha: 0.05))),
            child: Text('BLOCK REASON: ${job['blockReason']}', style: const TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.w900)),
          ),
        ],
      ]),
    );
  }

  Widget _infoRow(String emoji, String text) {
    return Row(children: [
      Container(width: 28, height: 28, decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: BorderRadius.circular(8)), child: Center(child: Text(emoji, style: const TextStyle(fontSize: 14)))),
      const SizedBox(width: 12),
      Text(text, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).textTheme.bodyMedium?.color)),
    ]);
  }

  Widget _actionBtn(bool isBlocked, VoidCallback onPres) {
    return InkWell(
      onTap: onPres,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isBlocked ? Colors.indigo.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Icon(isBlocked ? Icons.lock_open : Icons.block, size: 14, color: isBlocked ? Colors.indigo : Colors.red),
          const SizedBox(width: 8),
          Text(isBlocked ? 'UNBLOCK' : 'BLOCK', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: isBlocked ? Colors.indigo : Colors.red, letterSpacing: 0.5)),
        ]),
      ),
    );
  }

  Widget _statusBadge(bool isBlocked, bool isClosed) {
    Color color = isBlocked ? Colors.red : (isClosed ? Colors.grey : Colors.green);
    String text = isBlocked ? 'BLOCKED' : (isClosed ? 'CLOSED' : 'ACTIVE');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
    );
  }
}
extension on int {
  String get toLocaleString => toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
}
