import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../utils/date_utils.dart' as du;
import 'job_detail_screen.dart';

class CandidateDiscoverScreen extends StatefulWidget {
  const CandidateDiscoverScreen({super.key});
  @override
  State<CandidateDiscoverScreen> createState() => _CandidateDiscoverScreenState();
}

class _CandidateDiscoverScreenState extends State<CandidateDiscoverScreen> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  List<dynamic> _jobs = [];
  List<String> _preferredTypes = [];
  bool _isLoading = true;
  String? _error;
  int _unreadNotifs = 0;

  late TabController _tabController;
  
  // ── Filter state ────────────────────────────────────────────────────────
  final _searchCtrl = TextEditingController();
  String? _selectedDept;
  String? _selectedLocation;
  String _sortBy = 'newest'; // 'newest', 'salary_high', 'salary_low'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          _selectedDept = null;
          _selectedLocation = null;
        });
      }
    });
    _fetchJobs();
    _fetchUnread();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  bool _isRecommended(dynamic job) {
    if (_preferredTypes.isEmpty) return false;
    final dept = job['dept']?.toString() ?? '';
    return _preferredTypes.any((t) => t.toLowerCase() == dept.toLowerCase());
  }

  List<dynamic> get _baseJobs {
    if (_tabController.index == 0) {
      return _jobs.where((j) => _isRecommended(j)).toList();
    } else {
      return _jobs.where((j) => !_isRecommended(j)).toList();
    }
  }

  List<String> get _departments {
    final set = <String>{};
    for (var j in _baseJobs) {
      if (j['dept'] != null && j['dept'].toString().isNotEmpty) set.add(j['dept']);
    }
    return set.toList()..sort();
  }

  List<String> get _locations {
    final set = <String>{};
    for (var j in _baseJobs) {
      if (j['location'] != null && j['location'].toString().isNotEmpty) set.add(j['location']);
    }
    return set.toList()..sort();
  }

  List<dynamic> get _filtered {
    final q = _searchCtrl.text.toLowerCase();
    var results = _baseJobs.where((j) {
      if (q.isNotEmpty) {
        final title = (j['title'] ?? '').toString().toLowerCase();
        final owner = j['owner'];
        final company = (owner is Map && owner['meta'] is Map)
            ? (owner['meta']['company'] ?? '').toString().toLowerCase()
            : '';
        if (!title.contains(q) && !company.contains(q)) return false;
      }
      if (_selectedDept != null && j['dept'] != _selectedDept) return false;
      if (_selectedLocation != null && j['location'] != _selectedLocation) return false;
      return true;
    }).toList();

    // Apply Sorting
    if (_sortBy == 'salary_high') {
      results.sort((a, b) => (b['salary'] ?? 0).compareTo(a['salary'] ?? 0));
    } else if (_sortBy == 'salary_low') {
      results.sort((a, b) => (a['salary'] ?? 0).compareTo(b['salary'] ?? 0));
    } else {
      results.sort((a, b) => (b['createdAt'] ?? '').compareTo(a['createdAt'] ?? ''));
    }

    return results;
  }

  Future<void> _fetchJobs() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        _apiService.getJobs(),
        _apiService.getProfile(),
      ]);
      if (mounted) {
        final profile = results[1] as Map<String, dynamic>;
        final types = profile['preferredJobTypes'];
        setState(() {
          _jobs = results[0] as List<dynamic>;
          _preferredTypes = types is List ? types.cast<String>() : [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _fetchUnread() async {
    try {
      final data = await _apiService.getNotifications();
      if (mounted) setState(() => _unreadNotifs = data['unreadCount'] ?? 0);
    } catch (_) {}
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _selectedDept = null;
      _selectedLocation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Explore', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 24)),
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
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))
                ],
              ),
              labelColor: Colors.blueGrey.shade900,
              unselectedLabelColor: Colors.blueGrey.shade500,
              labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 13),
              unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'Recommended'),
                Tab(text: 'Explore Jobs'),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : _buildMainContent(context),
    );
  }

  Widget _buildMainContent(BuildContext context) {
    final filtered = _filtered;

    return Column(
      children: [
        // ── Search & Filters Row ─────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search roles...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _buildSortButton(context),
            ],
          ),
        ),

        // ── Chip Category Row ──────────────────────────────────────────
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _filterChip(
                label: _selectedDept ?? 'All Departments',
                isActive: _selectedDept != null,
                onTap: () => _showFilterPicker('Department', _departments, (v) => setState(() => _selectedDept = v)),
                icon: Icons.grid_view_rounded,
              ),
              const SizedBox(width: 8),
              _filterChip(
                label: _selectedLocation ?? 'Any Location',
                isActive: _selectedLocation != null,
                onTap: () => _showFilterPicker('Location', _locations, (v) => setState(() => _selectedLocation = v)),
                icon: Icons.location_on_rounded,
              ),
              if (_selectedDept != null || _selectedLocation != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: GestureDetector(
                    onTap: _clearFilters,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.pink.shade50, shape: BoxShape.circle),
                      child: Icon(Icons.close_rounded, size: 16, color: Colors.pink.shade700),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // ── Job List ─────────────────────────────────────────────────
        Expanded(
          child: filtered.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchJobs,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _buildJobCard(filtered[index]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildJobCard(dynamic job) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final owner = job['owner'];
    final companyName = (owner is Map && owner['meta'] is Map)
        ? owner['meta']['company'] ?? 'StaffUp Partner'
        : 'StaffUp Partner';
    
    final isRecommended = _isRecommended(job);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => JobDetailScreen(jobId: job['_id']),
          )).then((_) => _fetchJobs()),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primary.withValues(alpha: 0.1), primary.withValues(alpha: 0.05)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          companyName[0].toUpperCase(),
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w900,
                            color: primary,
                            fontSize: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            job['title'] ?? 'Role Title',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: Colors.blueGrey.shade900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            companyName,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Colors.blueGrey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isRecommended)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.amber.shade400, Colors.orange.shade500],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.amber.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bolt_rounded, size: 14, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              'MATCH',
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _iconInfo(Icons.location_on_rounded, job['location'] ?? 'Remote'),
                    const SizedBox(width: 16),
                    _iconInfo(Icons.payments_rounded, job['salary'] != null ? '\$${job['salary']}' : 'Competitive'),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        job['dept'] ?? 'General',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.blueGrey.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      du.timeAgo(job['createdAt']),
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.blueGrey.shade400,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _iconInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.blueGrey.shade400),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.blueGrey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _filterChip({required String label, required bool isActive, required VoidCallback onTap, required IconData icon}) {
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? primary.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isActive ? primary.withValues(alpha: 0.2) : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isActive ? primary : Colors.blueGrey.shade500),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isActive ? primary : Colors.blueGrey.shade700,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: isActive ? primary : Colors.blueGrey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildSortButton(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: IconButton(
        icon: const Icon(Icons.tune_rounded, size: 22, color: Color(0xFF4F46E5)),
        onPressed: () => _showSortPicker(context),
      ),
    );
  }

  void _showSortPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sort Jobs By', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 20)),
            const SizedBox(height: 20),
            _sortOption('newest', 'Newest First', Icons.history_rounded),
            _sortOption('salary_high', 'Highest Salary', Icons.trending_up_rounded),
            _sortOption('salary_low', 'Lowest Salary', Icons.trending_down_rounded),
          ],
        ),
      ),
    );
  }

  Widget _sortOption(String value, String label, IconData icon) {
    bool isSelected = _sortBy == value;
    return ListTile(
      onTap: () { setState(() => _sortBy = value); Navigator.pop(context); },
      leading: Icon(icon, color: isSelected ? const Color(0xFF4F46E5) : Colors.blueGrey.shade400),
      title: Text(label, style: GoogleFonts.plusJakartaSans(
        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
        color: isSelected ? const Color(0xFF4F46E5) : Colors.blueGrey.shade700,
      )),
      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFF4F46E5)) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  void _showFilterPicker(String title, List<String> items, ValueChanged<String?> onSelected) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, controller) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 22)),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemCount: items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ListTile(
                        onTap: () { onSelected(null); Navigator.pop(context); },
                        title: Text('All $title', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                      );
                    }
                    final item = items[index - 1];
                    return ListTile(
                      onTap: () { onSelected(item); Navigator.pop(context); },
                      title: Text(item, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 32),
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), shape: BoxShape.circle),
              child: Icon(Icons.search_off_rounded, size: 64, color: Colors.blueGrey.shade300),
            ),
            const SizedBox(height: 24),
            Text(
              'Keep on looking!',
              style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              'We couldn\'t find any jobs matching those filters.',
              style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade500, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _clearFilters,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A)),
              child: const Text('Clear All Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 80, color: Colors.pink.shade200),
            const SizedBox(height: 24),
            Text('Network Error', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(_error ?? 'Unable to connect to server', textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade500, fontWeight: FontWeight.w600)),
            const SizedBox(height: 32),
            ElevatedButton(onPressed: _fetchJobs, child: const Text('Try Again')),
          ],
        ),
      ),
    );
  }
}
