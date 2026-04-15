import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import 'apply_sheet.dart';
import '../../utils/date_utils.dart' as du;

class JobDetailScreen extends StatefulWidget {
  final String jobId;
  const JobDetailScreen({super.key, required this.jobId});
  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _job;
  bool _isLoading = true;
  bool _alreadyApplied = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        _api.getJobDetail(widget.jobId),
        _api.checkApplied(widget.jobId),
      ]);
      if (mounted) {
        setState(() {
          _job = results[0];
          _alreadyApplied = results[1]['applied'] == true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _apply() async {
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ApplySheet(jobId: widget.jobId),
    );
    if (applied == true && mounted) {
      setState(() => _alreadyApplied = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Application Submitted Successfully!', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // final primary = theme.colorScheme.primary;

    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) return _buildError();
    if (_job == null) return const Scaffold(body: Center(child: Text('Job not found')));

    final job = _job!;
    final owner = job['owner'];
    final companyName = (owner is Map && owner['meta'] is Map)
        ? owner['meta']['company'] ?? 'StaffUp Partner'
        : 'StaffUp Partner';
    
    final isRestricted = job['isBlocked'] == true || (owner is Map && owner['isBlocked'] == true);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context, job, companyName),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatsRow(job),
                  const SizedBox(height: 24),
                  if (isRestricted) _buildRestrictedBanner(),
                  const SizedBox(height: 12),
                  _buildSection('Description', job['description'] ?? 'No description provided'),
                  const SizedBox(height: 20),
                  _buildSection('Requirements', job['requirements'] ?? 'No specific requirements listed'),
                  const SizedBox(height: 24),
                  _buildCompanyCard(companyName, owner),
                  const SizedBox(height: 120), // Padding for FAB
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _buildApplyButton(isRestricted),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Map<String, dynamic> job, String company) {
    final primary = Theme.of(context).colorScheme.primary;
    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      stretch: true,
      backgroundColor: primary,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: [StretchMode.zoomBackground],
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [primary, primary.withValues(alpha: 0.8), const Color(0xFF312E81)],
                ),
              ),
            ),
            Positioned(
              bottom: 40,
              left: 24,
              right: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      job['dept'] ?? 'General',
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    job['title'] ?? 'Role',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.business_rounded, color: Colors.white60, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        company,
                        style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(Map<String, dynamic> job) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _infoChip(Icons.location_on_rounded, job['location'] ?? 'Remote', const Color(0xFF3B82F6)),
          const SizedBox(width: 12),
          _infoChip(Icons.payments_rounded, job['salary'] != null ? '\$${job['salary']}' : 'Competitive', const Color(0xFF10B981)),
          const SizedBox(width: 12),
          _infoChip(Icons.access_time_filled_rounded, du.timeAgo(job['createdAt']), const Color(0xFF6366F1)),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.blueGrey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildRestrictedBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.report_problem_rounded, color: Color(0xFFEA580C)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This job listing is currently restricted by administration.',
              style: GoogleFonts.plusJakartaSans(color: const Color(0xFF9A3412), fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.blueGrey.shade900),
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              height: 1.6,
              color: Colors.blueGrey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompanyCard(String name, dynamic owner) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primary.withValues(alpha: 0.05), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                name[0].toUpperCase(),
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, color: primary, fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.blueGrey.shade900),
                ),
                Text(
                  'StaffUp Verified Partner',
                  style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade500, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplyButton(bool isRestricted) {
    final primary = Theme.of(context).colorScheme.primary;
    final bool canApply = !isRestricted && !_alreadyApplied;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            if (canApply)
              BoxShadow(color: primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))
          ],
        ),
        child: ElevatedButton(
          onPressed: canApply ? _apply : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: _alreadyApplied ? Colors.blueGrey.shade100 : (isRestricted ? Colors.grey.shade400 : const Color(0xFF0F172A)),
            foregroundColor: _alreadyApplied ? Colors.blueGrey.shade500 : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _alreadyApplied ? Icons.check_circle_rounded : (isRestricted ? Icons.block_rounded : Icons.bolt_rounded),
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                _alreadyApplied ? 'Already Applied' : (isRestricted ? 'Listing Restricted' : 'Submit Application'),
                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.pink),
            const SizedBox(height: 20),
            Text('Couldn\'t Load Details', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 20)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
