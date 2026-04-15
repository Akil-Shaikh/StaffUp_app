import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';

class InterviewSelectionScreen extends StatefulWidget {
  final String applicationId;
  const InterviewSelectionScreen({super.key, required this.applicationId});
  @override
  State<InterviewSelectionScreen> createState() => _InterviewSelectionScreenState();
}

class _InterviewSelectionScreenState extends State<InterviewSelectionScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _application;
  bool _isLoading = true;
  String? _error;
  String? _selectedSlot;
  bool _isSubmitting = false;

  static const _months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  static const _dayNames = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];

  String _formatSlot(String raw) {
    try {
      final dt = DateTime.parse(raw);
      final d = _dayNames[dt.weekday - 1];
      final m = _months[dt.month - 1];
      final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '$d, ${dt.day} $m ${dt.year} \u2013 $h:${dt.minute.toString().padLeft(2, '0')} $ampm';
    } catch (_) {
      return raw;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final app = await _api.getApplicationDetail(widget.applicationId);
      if (mounted) setState(() { _application = app; _selectedSlot = app['selectedSlot']; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _confirmSlot() async {
    if (_selectedSlot == null) return;
    setState(() => _isSubmitting = true);
    try {
      await _api.selectInterviewSlot(appId: widget.applicationId, selectedSlot: _selectedSlot!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Interview slot confirmed ✓'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to confirm slot: $e'), backgroundColor: Colors.red),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Interview Slot'),
        backgroundColor: Theme.of(context).cardColor,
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
    final app = _application!;
    final slots = List<String>.from(app['interviewSlots'] ?? []);
    final vacancy = app['vacancyId'] is Map ? app['vacancyId'] as Map<String, dynamic> : {};
    final alreadySelected = app['selectedSlot'] != null && (app['interviewSlots'] == null || (app['interviewSlots'] as List).isEmpty);

    if (slots.isEmpty && !alreadySelected) {
      return _buildEmptySlots(primary, app);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primary, primary.withValues(alpha: 0.8)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.calendar_month, color: Colors.white70, size: 28),
              const SizedBox(height: 10),
              Text('Interview Invitation', style: GoogleFonts.inter(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('For: ${vacancy['title'] ?? 'Job Position'}',
                style: const TextStyle(color: Colors.white70, fontSize: 14)),
              if (alreadySelected) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('Confirmed: ${_formatSlot(app['selectedSlot'])}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ],
            ]),
          ),
          const SizedBox(height: 24),

          if (alreadySelected) ...[
            _infoCard(primary),
          ] else ...[
            Text('Available Time Slots', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Choose a time that works best for you.',
              style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            const SizedBox(height: 16),

            ...slots.map((slot) => _slotCard(slot, primary)),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: (_selectedSlot == null || _isSubmitting) ? null : _confirmSlot,
                icon: _isSubmitting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.check_circle_outline),
                label: Text(_isSubmitting ? 'Confirming…' : 'Confirm My Slot',
                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _slotCard(String slot, Color primary) {
    final isSelected = _selectedSlot == slot;
    return GestureDetector(
      onTap: () => setState(() => _selectedSlot = slot),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? primary.withValues(alpha: 0.08) : Colors.white,
          border: Border.all(
            color: isSelected ? primary : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: isSelected
              ? [BoxShadow(color: primary.withValues(alpha: 0.15), blurRadius: 8)]
              : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4)],
        ),
        child: Row(children: [
          Icon(
            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: isSelected ? primary : Colors.grey,
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_formatSlot(slot), style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isSelected ? primary : Colors.black87,
            )),
          ])),
          if (isSelected) Icon(Icons.check_circle, color: primary, size: 20),
        ]),
      ),
    );
  }

  Widget _infoCard(Color primary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(children: [
        const Icon(Icons.check_circle, color: Colors.green),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Slot Confirmed', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
          Text('You\'ve already selected your interview slot. The recruiter will be in touch.',
            style: TextStyle(color: Colors.green.shade800, fontSize: 13)),
        ])),
      ]),
    );
  }

  Widget _buildEmptySlots(Color primary, Map<String, dynamic> app) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.schedule, size: 70, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text('No slots yet', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('The recruiter hasn\'t proposed interview times yet. Check back soon.',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[500])),
          const SizedBox(height: 24),
          ElevatedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Refresh')),
        ]),
      ),
    );
  }

  Widget _buildError() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.wifi_off, size: 60, color: Colors.red),
      const SizedBox(height: 16),
      const Text('Could not load interview details'),
      const SizedBox(height: 12),
      ElevatedButton(onPressed: _load, child: const Text('Retry')),
    ]));
  }
}
