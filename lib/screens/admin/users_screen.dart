import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _apiService = ApiService();
  List<dynamic> _users = [];
  bool _isLoading = true;
  String? _error;

  // Search and Filter State
  String _searchTerm = "";
  String _statusFilter = "All";
  String _verificationFilter = "All"; // All, Verified, Unverified

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
    _fetchUsers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);
    try {
      final users = await _apiService.getAdminUsers();
      if (mounted) setState(() { _users = users; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  List<dynamic> get _filteredUsers {
    final tabIndex = _tabController.index;
    final role = switch(tabIndex) {
      0 => 'candidate',
      1 => 'recruiter',
      _ => 'admin',
    };

    return _users.where((user) {
      final matchesSearch = (user['name'] ?? '').toString().toLowerCase().contains(_searchTerm.toLowerCase()) ||
          (user['email'] ?? '').toString().toLowerCase().contains(_searchTerm.toLowerCase());
      
      final matchesRole = user['role'] == role;
      
      final matchesStatus = _statusFilter == "All" ||
          (_statusFilter == "Blocked" ? user['isBlocked'] == true : user['isBlocked'] != true);
      
      bool matchesVerification = true;
      if (role == 'recruiter' && _verificationFilter != "All") {
        matchesVerification = _verificationFilter == "Verified" 
            ? user['isVerified'] == true 
            : user['isVerified'] != true;
      }

      return matchesSearch && matchesRole && matchesStatus && matchesVerification;
    }).toList();
  }

  Future<void> _toggleBlock(Map<String, dynamic> user) async {
    final isBlocked = user['isBlocked'] ?? false;
    String reason = '';

    if (!isBlocked) {
      final result = await showDialog<String>(
        context: context,
        builder: (context) {
          final controller = TextEditingController();
          return AlertDialog(
            title: Text('Suspend Account', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900)),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Reason for suspension (Required)', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, controller.text),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                child: const Text('Confirm Suspension'),
              ),
            ],
          );
        },
      );
      if (result == null || result.trim().isEmpty) return;
      reason = result;
    }

    try {
      await _apiService.updateUserBlockStatus(user['_id'], !isBlocked, reason);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Account ${!isBlocked ? 'suspended' : 'restored'}')));
        _fetchUsers();
      }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
  }

  Future<void> _toggleVerify(Map<String, dynamic> user) async {
    final isVerified = user['isVerified'] ?? false;
    try {
      await _apiService.updateUserVerificationStatus(user['_id'], !isVerified);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Account ${!isVerified ? 'verified' : 'unverified'}')));
        _fetchUsers();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    if (_isLoading && _users.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(primary),
          if (_error != null)
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.all(20),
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
                   _buildFilters(primary, _tabController.index),
                   const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          _buildUserList(),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(Color primary) {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      backgroundColor: primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, primary.withValues(alpha: 0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'User Management',
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Central directory for all platform accounts',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Candidates'),
          Tab(text: 'Recruiters'),
          Tab(text: 'Admins'),
        ],
        indicatorColor: Colors.white,
        indicatorWeight: 4,
        labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 14),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
      ),
      actions: [IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _fetchUsers)],
    );
  }

  Widget _buildStatsHeader(Color primary) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: primary.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16)),
          child: Icon(Icons.group_outlined, color: primary),
        ),
        const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('TOTAL ACCOUNTS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
          Text('${_users.length}', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w900)),
        ]),
      ]),
    );
  }

  Widget _buildFilters(Color primary, int tabIndex) {
    return Column(children: [
      TextField(
        onChanged: (v) => setState(() => _searchTerm = v),
        decoration: InputDecoration(
          hintText: 'Search by name or email...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Theme.of(context).cardColor,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.1))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.1))),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
         Expanded(child: _buildDropdown(_statusFilter, ["All", "Active", "Blocked"], (v) => setState(() => _statusFilter = v!))),
         if (tabIndex == 1) ...[
           const SizedBox(width: 12),
           Expanded(child: _buildDropdown(_verificationFilter, ["All", "Verified", "Unverified"], (v) => setState(() => _verificationFilter = v!))),
         ],
      ]),
    ]);
  }

  Widget _buildDropdown(String current, List<String> items, ValueChanged<String?>? onChange) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)))).toList(),
          onChanged: onChange,
          isExpanded: true,
        ),
      ),
    );
  }

  Widget _buildUserList() {
    final filtered = _filteredUsers;
    if (filtered.isEmpty) {
      return SliverFillRemaining(child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.person_search_outlined, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        Text('No users match your filters', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
      ])));
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((ctx, i) {
          final user = filtered[i];
          final isBlocked = user['isBlocked'] == true;
          return _userCard(user, isBlocked);
        }, childCount: filtered.length),
      ),
    );
  }

  Widget _userCard(Map user, bool isBlocked) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isBlocked ? Colors.red.withValues(alpha: 0.05) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isBlocked ? Colors.red.withValues(alpha: 0.2) : Theme.of(context).dividerColor.withValues(alpha: 0.1)),
      ),
      child: Column(children: [
        Row(children: [
           Container(
             width: 48, height: 48,
             decoration: BoxDecoration(
               color: isBlocked ? Colors.red.withValues(alpha: 0.1) : Theme.of(context).primaryColor.withValues(alpha: 0.1),
               borderRadius: BorderRadius.circular(16),
             ),
             child: Center(child: Text((user['name'] ?? 'U')[0].toUpperCase(), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: isBlocked ? Colors.red : Colors.indigo))),
           ),
           const SizedBox(width: 16),
           Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             Row(children: [
               Text(user['name'] ?? 'Unknown', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 16, color: isBlocked ? Colors.red : Theme.of(context).textTheme.titleMedium?.color)),
               const SizedBox(width: 8),
               _roleBadge(user['role'] ?? 'candidate'),
               if (user['role'] == 'recruiter') ...[
                 const SizedBox(width: 8),
                 Icon(
                   user['isVerified'] == true ? Icons.verified : Icons.do_not_disturb_on_outlined,
                   size: 14,
                   color: user['isVerified'] == true ? Colors.blue : Colors.orange,
                 ),
               ],
             ]),
             Text(user['email'] ?? '', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
           ])),
           if (user['role'] == 'recruiter')
             IconButton(
               onPressed: () => _toggleVerify(Map<String, dynamic>.from(user)),
               icon: Icon(
                 user['isVerified'] == true ? Icons.check_circle : Icons.verified_outlined,
                 color: user['isVerified'] == true ? Colors.blue : Colors.grey,
                 size: 20,
               ),
               tooltip: user['isVerified'] == true ? 'Unverify' : 'Verify Recruiter',
             ),
           if (user['role'] != 'admin')
             IconButton(
               onPressed: () => _toggleBlock(Map<String, dynamic>.from(user)),
               icon: Icon(isBlocked ? Icons.lock_open : Icons.lock_person, color: isBlocked ? Colors.green : Colors.red, size: 20),
             ),
        ]),
        if (user['role'] == 'recruiter' || user['role'] == 'candidate') ...[
          const Divider(height: 24),
          Row(children: [
            const Icon(Icons.info_outline, size: 14, color: Colors.grey),
            const SizedBox(width: 8),
            Text(user['role'] == 'recruiter' ? 'Org: ${user['meta']?['company'] ?? 'N/A'}' : 'Exp: ${user['meta']?['experience'] ?? 'Not Specified'}', 
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          ]),
        ],
        if (isBlocked) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withValues(alpha: 0.2))),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red),
              const SizedBox(width: 8),
              Expanded(child: Text('Reason: ${user['blockReason'] ?? 'Administrative decision'}', style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold))),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _roleBadge(String role) {
    Color color = switch (role) {
      'admin' => Colors.purple,
      'recruiter' => Colors.indigo,
      _ => Colors.teal,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.05), border: Border.all(color: color.withValues(alpha: 0.2)), borderRadius: BorderRadius.circular(8)),
      child: Text(role.toUpperCase(), style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
    );
  }
}
