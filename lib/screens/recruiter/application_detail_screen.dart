import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../services/api_config.dart';
import '../../utils/date_utils.dart' as du;

class RecruiterApplicationDetailScreen extends StatefulWidget {
  final String applicationId;
  const RecruiterApplicationDetailScreen({super.key, required this.applicationId});
  @override
  State<RecruiterApplicationDetailScreen> createState() => _RecruiterApplicationDetailScreenState();
}

class _RecruiterApplicationDetailScreenState extends State<RecruiterApplicationDetailScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _app;
  bool _isLoading = true;
  String? _error;
  bool _isActing = false;

  // Scheduling State
  bool _isScheduling = false;
  final List<DateTime> _slots = [DateTime.now().add(const Duration(hours: 24))];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final app = await _api.getRecruiterApplicationDetail(widget.applicationId);
      if (mounted) setState(() { _app = app; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _handleDecision(String decision) async {
    // Slot Guard Logic Mirroring React
    if (decision == 'Hire') {
      final vacancy = _app!['vacancyId'] as Map<String, dynamic>;
      final slots = vacancy['slots'] as Map<String, dynamic>;
      final filled = slots['filled'] ?? 0;
      final total = slots['total'] ?? 0;

      if (filled + 1 >= total) {
        final choice = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Final Slot Warning'),
            content: Text('Hiring fills the last slot ($total/$total). All other active applicants will be dropped.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(ctx, 'increase'), child: const Text('Increase Slots')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, 'proceed'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                child: const Text('Proceed (Drop Others)'),
              ),
            ],
          ),
        );

        if (choice == 'cancel' || choice == null) return;
        if (choice == 'increase') {
          // Future: Redirect to job edit or show a quick field
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please increase job slots in Edit Job first.')));
          return;
        }
      }
    }

    setState(() => _isActing = true);
    try {
      await _api.makeDecision(appId: widget.applicationId, decision: decision);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Candidate marked as $decision'), backgroundColor: Colors.green));
        _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _scheduleInterview() async {
    if (_slots.isEmpty) return;
    setState(() => _isActing = true);
    try {
      final slotsIso = _slots.map((d) => d.toIso8601String()).toList();
      await _api.scheduleInterview(appId: widget.applicationId, interviewSlots: slotsIso);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Interview invitation dispatched'), backgroundColor: Colors.green));
        setState(() { _isScheduling = false; _slots.clear(); _slots.add(DateTime.now().add(const Duration(hours: 24))); });
        _load();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) return Scaffold(body: _buildError());

    final app = _app!;
    final primary = Theme.of(context).colorScheme.primary;
    final candidate = app['applicantId'] is Map ? app['applicantId'] as Map<String, dynamic> : {};
    final vacancy = app['vacancyId'] is Map ? app['vacancyId'] as Map<String, dynamic> : {};
    final status = app['status'] as String? ?? 'Pending';
    final isJobBlocked = vacancy['isBlocked'] == true;
    final isCandidateBlocked = candidate['isBlocked'] == true;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(candidate, vacancy, status, primary),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   if (isCandidateBlocked && !['Hired', 'Dropped'].contains(status))
                    _buildAlert('Candidate Account Restricted', 
                      'This candidate\'s account has been temporarily restricted by administrators.', Colors.amber),
                  
                  if (isJobBlocked && !['Hired', 'Dropped'].contains(status))
                    _buildAlert('Job Management Restricted', 
                      'This job has been blocked by administrators. Hiring actions are suspended.', Colors.red),

                  _buildExperienceCard(candidate),
                  const SizedBox(height: 16),
                  _buildResumeCard(app, candidate),
                  const SizedBox(height: 32),
                  
                  Text('Application Status & Progress', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w900, color: primary)),
                  const SizedBox(height: 8),
                  Text('Visualizing the candidate journey', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                  const SizedBox(height: 24),
                  
                  _buildTimeline(app, status, primary),
                  
                  const SizedBox(height: 48),
                  if (!isJobBlocked && !isCandidateBlocked && !['Hired', 'Dropped'].contains(status))
                    _buildActionCenter(status, primary),
                  
                  if (status == 'Hired' && !isJobBlocked && !isCandidateBlocked)
                    _buildRevertRow(),

                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(Map cand, Map job, String status, Color primary) {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primary, primary.withValues(alpha: 0.85)],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 100, 24, 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text((cand['name'] ?? 'U')[0], style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(cand['name'] ?? 'Unknown', style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                    Text(cand['email'] ?? '', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14)),
                    const SizedBox(height: 8),
                    _statusBadge(status),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlert(String title, String subtitle, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, color: color, size: 28),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title.toUpperCase(), style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w900, color: color)),
          Text(subtitle, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 13, height: 1.4)),
        ])),
      ]),
    );
  }

  Widget _buildExperienceCard(Map cand) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.indigo.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.work_outline, color: Colors.indigo),
        ),
        const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('EXPERIENCE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
          Text(cand['meta']?['experience']?.toString() ?? 'Entry Level', 
            style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w900)),
        ]),
      ]),
    );
  }

  Widget _buildResumeCard(Map app, Map cand) {
    return InkWell(
      onTap: () async {
        final path = app['appliedResume'] ?? cand['resume'];
        if (path == null) return;
        final url = Uri.parse('${ApiConfig.baseUrl.replaceAll('/api', '')}$path');
        launchUrl(url, mode: LaunchMode.externalApplication);
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(children: [
          const Icon(Icons.picture_as_pdf_outlined, color: Colors.white, size: 28),
          const SizedBox(width: 16),
          const Expanded(child: Text('VIEW DETAILED RESUME', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1))),
          Icon(Icons.arrow_forward_ios, color: Colors.white.withValues(alpha: 0.5), size: 16),
        ]),
      ),
    );
  }

  Widget _buildTimeline(Map app, String status, Color primary) {
    return Column(
      children: [
        _timelineStep('Application Submitted', 'Received on ${du.formatDate(app['createdAt'])}', Icons.description_outlined, true, primary),
        
        if (app['interviewSlots']?.isNotEmpty == true || app['selectedSlot'] != null || ['Interviewing', 'Present', 'Shortlisted', 'Hired'].contains(status))
          _timelineStep('Interview Stage', 
            app['selectedSlot'] != null ? 'Confirmed for ${du.formatDate(app['selectedSlot'])}' 
            : (status == 'Interviewing' ? 'Awaiting candidate selection' : 'Interview phase completed'),
            Icons.event_note_outlined, ['Present', 'Shortlisted', 'Hired'].contains(status), primary),

        if (status == 'Shortlisted' || status == 'Hired' || (status == 'Dropped' && app['previousStatus'] == 'Shortlisted'))
          _timelineStep('Final Shortlist', 'Moved to high-priority talent pool', Icons.bookmark_added_outlined, ['Hired'].contains(status) || status == 'Shortlisted', Colors.purple),

        if (status == 'Hired')
          _timelineStep('Offer Accepted', 'Candidates onboarded on ${du.formatDate(app['updatedAt'])}', Icons.check_circle_outline, true, Colors.green, isLast: true),

        if (status == 'Dropped')
          _timelineStep('Candidacy Terminated', app['dropReason'] ?? 'Not selected for this role at this time', Icons.cancel_outlined, true, Colors.red, isLast: true),
      ],
    );
  }

  Widget _timelineStep(String title, String subtitle, IconData icon, bool isDone, Color color, {bool isLast = false}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: isDone ? color : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
                boxShadow: isDone ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8)] : null,
              ),
              child: Icon(isDone ? Icons.check : icon, size: 16, color: isDone ? Colors.white : color),
            ),
            if (!isLast) Expanded(child: Container(width: 2, color: color.withValues(alpha: 0.1), margin: const EdgeInsets.symmetric(vertical: 4))),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900, fontSize: 16, color: isDone ? Colors.black : Colors.grey)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 12, height: 1.4)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCenter(String status, Color primary) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('RECRUITER ACTIONS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
      const SizedBox(height: 16),
      if (status == 'Pending' && !_isScheduling)
        Row(children: [
          Expanded(child: _actionBtn('INVITE TO INTERVIEW', primary, () => setState(() => _isScheduling = true))),
          const SizedBox(width: 12),
          Expanded(child: _actionBtn('REJECT', Colors.red, () => _handleDecision('Drop'), outline: true)),
        ]),
      
      if (_isScheduling) _buildSchedulingForm(primary),

      if (status == 'Interviewing' && _app!['selectedSlot'] != null)
        Row(children: [
          Expanded(child: _actionBtn('MARK PRESENT', Colors.green, () => _handleDecision('Present'))),
          const SizedBox(width: 12),
          Expanded(child: _actionBtn('NO SHOW', Colors.red, () => _handleDecision('Absent'), outline: true)),
        ]),

      if (status == 'Present')
        Column(children: [
          Row(children: [
            Expanded(child: _actionBtn('HIRE CANDIDATE', Colors.green, () => _handleDecision('Hire'))),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _actionBtn('SHORTLIST', Colors.purple, () => _handleDecision('Shortlist'), outline: true)),
            const SizedBox(width: 12),
            Expanded(child: _actionBtn('REJECT', Colors.red, () => _handleDecision('Drop'), outline: true)),
          ]),
        ]),

      if (status == 'Shortlisted')
        Row(children: [
          Expanded(child: _actionBtn('OFFER ROLE (HIRE)', Colors.green, () => _handleDecision('Hire'))),
          const SizedBox(width: 12),
          Expanded(child: _actionBtn('REJECT', Colors.red, () => _handleDecision('Drop'), outline: true)),
        ]),
    ]);
  }

  Widget _buildSchedulingForm(Color primary) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade200)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('PROPOSE SLOTS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
          IconButton(onPressed: () => setState(() => _isScheduling = false), icon: const Icon(Icons.close)),
        ]),
        const SizedBox(height: 16),
        ..._slots.asMap().entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            Expanded(
              child: _datePickerBtn(e.value, (d) => setState(() => _slots[e.key] = d)),
            ),
            if (_slots.length > 1) ...[
              const SizedBox(width: 8),
              IconButton(onPressed: () => setState(() => _slots.removeAt(e.key)), icon: const Icon(Icons.remove_circle_outline, color: Colors.grey)),
            ],
          ]),
        )),
        TextButton.icon(
          onPressed: () => setState(() => _slots.add(DateTime.now().add(const Duration(hours: 24)))),
          icon: const Icon(Icons.add), label: const Text('Add another availability')
        ),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: _actionBtn('DISPATCH INVITATION', Colors.black, _scheduleInterview)),
      ]),
    );
  }

  Widget _datePickerBtn(DateTime value, ValueChanged<DateTime> onPick) {
    return InkWell(
      onTap: () async {
        final d = await showDatePicker(context: context, initialDate: value, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 90)));
        if (d != null && mounted) {
          final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(value));
          if (t != null) onPick(DateTime(d.year, d.month, d.day, t.hour, t.minute));
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(du.formatDate(value.toIso8601String()), style: const TextStyle(fontWeight: FontWeight.bold)),
          const Icon(Icons.calendar_month, size: 18),
        ]),
      ),
    );
  }

  Widget _actionBtn(String label, Color color, VoidCallback? onPres, {bool outline = false}) {
    if (outline) {
      return OutlinedButton(
        onPressed: _isActing ? null : onPres,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color, width: 2),
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
      );
    }
    return ElevatedButton(
      onPressed: _isActing ? null : onPres,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
      child: _isActing ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                       : Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
    );
  }

  Widget _buildRevertRow() {
    return Column(children: [
      const Divider(height: 48),
      Row(children: [
         Expanded(child: _actionBtn('REVERT TO SHORTLIST', Colors.grey, () => _handleDecision('Shortlist'), outline: true)),
         const SizedBox(width: 12),
         Expanded(child: _actionBtn('REVERT & DROP', Colors.red, () => _handleDecision('Drop'), outline: true)),
      ]),
    ]);
  }

  Widget _statusBadge(String status) {
    Color color = switch (status) {
      'Hired' => Colors.green,
      'Dropped' => Colors.red,
      'Shortlisted' => Colors.purple,
      'Interviewing' || 'Present' => Colors.orange,
      _ => Colors.white.withValues(alpha: 0.5),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(status == 'Present' ? 'INTERVIEWING' : status.toUpperCase(), 
        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
    );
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
