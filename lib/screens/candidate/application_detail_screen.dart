import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../utils/date_utils.dart' as du;
import 'interview_selection_screen.dart';

class CandidateApplicationDetailScreen extends StatefulWidget {
  final String applicationId;
  const CandidateApplicationDetailScreen({super.key, required this.applicationId});
  @override
  State<CandidateApplicationDetailScreen> createState() => _CandidateApplicationDetailScreenState();
}

class _CandidateApplicationDetailScreenState extends State<CandidateApplicationDetailScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _app;
  bool _isLoading = true;
  String? _error;

  static const _months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  static const _dayNames = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final app = await _api.getApplicationDetail(widget.applicationId);
      if (mounted) setState(() { _app = app; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '';
    try {
      final dt = DateTime.parse(raw.toString());
      final d = _dayNames[dt.weekday - 1];
      final m = _months[dt.month - 1];
      final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '$d, ${dt.day} $m ${dt.year} – $h:${dt.minute.toString().padLeft(2, '0')} $ampm';
    } catch (_) {
      return raw.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Details'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(primary),
    );
  }

  Widget _buildContent(Color primary) {
    final app = _app!;
    final vacancy = app['vacancyId'] is Map ? app['vacancyId'] as Map<String, dynamic> : <String, dynamic>{};
    final status = app['status'] as String? ?? 'Pending';
    final jobRemoved = app['jobRemoved'] == true;
    final jobRemovedMsg = app['jobRemovedMessage'] as String?;
    final dropReason = app['dropReason'] as String?;

    final owner = vacancy['owner'];
    final company = (owner is Map && owner['meta'] is Map)
        ? owner['meta']['company'] ?? 'Unknown Company'
        : 'Unknown Company';

    final hasSelectedSlot = app['selectedSlot'] != null && app['selectedSlot'].toString().isNotEmpty;
    final hasInterviewSlots = app['interviewSlots'] is List && (app['interviewSlots'] as List).isNotEmpty;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Premium Timeline ─────────────────────────────────────────────
          _buildPremiumTimeline(status, primary),
          const SizedBox(height: 20),

          // ── Status Action Box (Premium Feedback) ────────────────────────
          _buildStatusActionBox(status, hasSelectedSlot, hasInterviewSlots, dropReason, jobRemoved, primary),
          const SizedBox(height: 16),

          // ── Job Removed Banner ──────────────────────────────────────────
          if (jobRemoved)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(children: [
                Icon(Icons.info_outline, size: 18, color: Colors.red.shade400),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  jobRemovedMsg ?? 'This job post has been closed by admin or recruiter.',
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                )),
              ]),
            ),

          // ── Job Details ─────────────────────────────────────────────────
          _card(title: 'Job Post Details', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(vacancy['title'] ?? 'Unknown Position',
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            _infoRow(Icons.business, company),
            if (vacancy['dept'] != null) _infoRow(Icons.category, vacancy['dept']),
            if (vacancy['location'] != null) _infoRow(Icons.location_on_outlined, vacancy['location']),
            if (vacancy['salary'] != null) _infoRow(Icons.attach_money, '\$${vacancy['salary']}'),
            _infoRow(Icons.description_outlined, '${vacancy['totalApplications'] ?? (app['totalApplications'] ?? 0)} people applied'),
            if (app['createdAt'] != null) _infoRow(Icons.send, 'Applied on ${du.formatDate(app['createdAt'])}'),
            if (app['updatedAt'] != null && app['updatedAt'] != app['createdAt'])
              _infoRow(Icons.update, 'Status updated ${du.timeAgo(app['updatedAt'])}'),
          ])),
          const SizedBox(height: 14),

          // ── Description ─────────────────────────────────────────────────
          if (vacancy['description'] != null && vacancy['description'].toString().isNotEmpty)
            _card(title: 'Job Description',
            child: Text(
              vacancy['description'],
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.8) ?? Colors.grey[700], fontSize: 14, height: 1.6),
            )),

          if (vacancy['description'] != null) const SizedBox(height: 14),

          // ── Requirements ────────────────────────────────────────────────
          if (vacancy['requirements'] != null && vacancy['requirements'].toString().isNotEmpty)
            _card(title: 'Core Requirements', child: vacancy['requirements'] is List
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: (vacancy['requirements'] as List).map<Widget>((req) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        margin: const EdgeInsets.only(top: 6, right: 10),
                        width: 6, height: 6,
                        decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
                      ),
                      Expanded(child: Text(req.toString(), style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color ?? Colors.grey[700], fontSize: 14))),
                    ]),
                  )).toList(),
                )
              : Text(
                  vacancy['requirements'].toString(),
                  style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color ?? Colors.grey[700], fontSize: 14, height: 1.6),
                ),
            ),

          if (vacancy['requirements'] != null) const SizedBox(height: 14),

          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  Widget _buildPremiumTimeline(String status, Color primary) {
    bool isDropped = status == 'Dropped';
    String previousStatus = _app!['previousStatus'] ?? 'Pending';
    
    // Define steps
    List<String> steps = ['Submitted', 'Interview', 'Review', 'Decision'];
    
    // Calculate active step index
    int activeStep;
    if (isDropped) {
      // Determine at which stage it was dropped
      activeStep = switch (previousStatus) {
        'Pending' => 0,
        'Interviewing' => 1,
        'Present' || 'Shortlisted' => 2,
        _ => 1,
      };
    } else {
      activeStep = switch (status) {
        'Pending' => 0,
        'Interviewing' => 1,
        'Present' || 'Shortlisted' => 2,
        'Hired' => 3,
        _ => 0,
      };
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20)],
      ),
      child: Column(
        children: [
          Stack(
            children: [
              // Background Line
              Positioned(
                top: 20, left: 30, right: 30,
                child: Container(height: 3, color: Colors.grey.withValues(alpha: 0.1)),
              ),
              // Active Line
              if (activeStep > 0 || (isDropped && activeStep >= 0))
                Positioned(
                  top: 20, left: 30,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    height: 3,
                    width: (MediaQuery.of(context).size.width - 110) * (activeStep / (steps.length - 1)),
                    color: primary.withValues(alpha: 0.5),
                  ),
                ),
              // Steps
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(steps.length, (i) {
                  bool isPast = i < activeStep;
                  bool isCurrent = i == activeStep;
                  bool isTerminal = i == steps.length - 1;
                  
                  Color color = isPast || isCurrent ? primary : Colors.grey.shade300;
                  if (isDropped && isCurrent) color = Colors.red;
                  if (!isDropped && isTerminal && status == 'Hired') color = Colors.green;

                  IconData icon = switch (i) {
                    0 => Icons.description_outlined,
                    1 => Icons.forum_outlined,
                    2 => Icons.rate_review_outlined,
                    3 => isDropped ? Icons.cancel_outlined : (status == 'Hired' ? Icons.emoji_events_outlined : Icons.flag_outlined),
                    _ => Icons.circle,
                  };

                  return Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: isCurrent ? color : (isPast ? color.withValues(alpha: 0.1) : Colors.white),
                          shape: BoxShape.circle,
                          border: Border.all(color: color, width: 2.5),
                          boxShadow: isCurrent ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10, spreadRadius: 2)] : null,
                        ),
                        child: Icon(
                          isPast ? Icons.check : icon, 
                          color: isCurrent ? Colors.white : color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isTerminal ? (isDropped ? 'Concluded' : (status == 'Hired' ? 'Hired' : 'Decision')) : steps[i],
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, 
                          fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                          color: isCurrent ? color : Colors.grey.shade500,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ),
          if (isDropped) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Application process concluded at the ${steps[activeStep]} stage.',
                      style: GoogleFonts.plusJakartaSans(color: Colors.red.shade700, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildStatusActionBox(String status, bool hasSelectedSlot, bool hasInterviewSlots, String? dropReason, bool jobRemoved, Color primary) {
    if (status == 'Hired') {
      return _actionCard(
        title: 'Offer Extended!',
        message: 'Congratulations! You have been selected for this position. The recruitment team will contact you soon with the details.',
        icon: Icons.celebration,
        color: Colors.green,
      );
    }
    if (status == 'Dropped') {
      return _actionCard(
        title: 'Application Concluded',
        message: dropReason ?? 'We appreciate your interest, but the team has decided not to proceed with your application at this time.',
        icon: Icons.info_outline,
        color: Colors.red,
      );
    }
    if (status == 'Shortlisted') {
      return _actionCard(
        title: 'You\'ve Been Shortlisted!',
        message: 'Great news! You are among the top candidates. One final review step remains before the hiring decision.',
        icon: Icons.star,
        color: Colors.orange,
      );
    }
    if (status == 'Present') {
      return _actionCard(
        title: 'Interview Completed',
        message: 'Thank you for attending the interview. The team is currently reviewing your performance. We\'ll update you soon.',
        icon: Icons.fact_check,
        color: Colors.teal,
      );
    }
    if (status == 'Interviewing') {
      if (hasSelectedSlot) {
        return _actionCard(
          title: 'Interview Confirmed',
          message: 'Your interview is scheduled for ${_formatDate(_app!['selectedSlot'])}.',
          icon: Icons.event_available,
          color: Colors.blue,
          action: ElevatedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => InterviewSelectionScreen(applicationId: widget.applicationId),
            )).then((_) => _load()),
            icon: const Icon(Icons.calendar_view_day),
            label: const Text('View Details'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
          ),
        );
      } else if (hasInterviewSlots && !jobRemoved) {
        return _actionCard(
          title: 'Select Interview Slot',
          message: 'The recruiter has offered several time slots for your interview. Please pick one that suits you.',
          icon: Icons.notification_important,
          color: Colors.orange,
          action: ElevatedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => InterviewSelectionScreen(applicationId: widget.applicationId),
            )).then((_) => _load()),
            icon: const Icon(Icons.calendar_month),
            label: const Text('Pick a Slot'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
          ),
        );
      }
    }
    
    // Default Pending or Interviewing without slots yet
    return _actionCard(
      title: status == 'Pending' ? 'Application Received' : 'Review in Progress',
      message: status == 'Pending' 
        ? 'Your application has been successfully submitted. We\'ll notify you once the recruiter reviews it.'
        : 'Recruiter is currently setting up the next steps for your application.',
      icon: status == 'Pending' ? Icons.mark_email_read : Icons.manage_search,
      color: primary,
    );
  }

  Widget _actionCard({required String title, required String message, required IconData icon, required Color color, Widget? action}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16))),
          ]),
          const SizedBox(height: 10),
          Text(message, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 13.5, height: 1.5)),
          if (action != null) ...[
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: action),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(children: [
        Icon(icon, size: 16, color: Colors.grey[500]),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey[600], fontSize: 14))),
      ]),
    );
  }

  Widget _card({String? title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null) ...[
          Text(title.toUpperCase(), style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.1, color: Colors.grey)),
          const SizedBox(height: 12),
        ],
        child,
      ]),
    );
  }

  Widget _buildError() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline, size: 60, color: Colors.red),
      const SizedBox(height: 16),
      const Text('Could not load application detail'),
      const SizedBox(height: 12),
      ElevatedButton(onPressed: _load, child: const Text('Retry')),
    ]));
  }
}
