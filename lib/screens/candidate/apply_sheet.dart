import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';

class ApplySheet extends StatefulWidget {
  final String jobId;
  const ApplySheet({super.key, required this.jobId});
  @override
  State<ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<ApplySheet> {
  final _api = ApiService();
  String? _customResumePath;
  String? _customResumeFileName;
  bool _useDefaultResume = true;
  bool _isSubmitting = false;

  Future<void> _pickResume() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (result != null) {
      setState(() {
        _customResumePath = result.files.single.path;
        _customResumeFileName = result.files.single.name;
        _useDefaultResume = false;
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    try {
      await _api.applyToJob(
        jobId: widget.jobId,
        resumePath: _useDefaultResume ? null : _customResumePath,
      );
      if (mounted) Navigator.pop(context, true); // true = success
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Application failed: $e', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(24, 12, 24, 32 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Quick Apply',
            style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.blueGrey.shade900),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose which resume you\'d like to send to the recruiter.',
            style: GoogleFonts.plusJakartaSans(color: Colors.blueGrey.shade500, fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 28),

          _buildSelectionCard(
            title: 'Primary Resume',
            subtitle: 'Recommended — From your profile',
            icon: Icons.assignment_turned_in_rounded,
            isSelected: _useDefaultResume,
            onTap: () => setState(() => _useDefaultResume = true),
          ),
          const SizedBox(height: 16),
          _buildSelectionCard(
            title: 'Custom Upload',
            subtitle: _customResumeFileName ?? 'Upload a specific CV for this role',
            icon: Icons.cloud_upload_rounded,
            isSelected: !_useDefaultResume,
            onTap: () {
              setState(() => _useDefaultResume = false);
              _pickResume();
            },
            showCheck: _customResumePath != null,
          ),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: (_isSubmitting || (!_useDefaultResume && _customResumePath == null)) ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.send_rounded, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          'Confirm Application',
                          style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    bool showCheck = false,
  }) {
    final primary = Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? primary.withValues(alpha: 0.04) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? primary : const Color(0xFFF1F5F9),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? primary.withValues(alpha: 0.1) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: isSelected ? primary : Colors.blueGrey.shade400, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: isSelected ? primary : Colors.blueGrey.shade900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: isSelected ? primary.withValues(alpha: 0.7) : Colors.blueGrey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(showCheck ? Icons.check_circle_rounded : Icons.radio_button_checked_rounded, color: primary)
            else
              Icon(Icons.radio_button_off_rounded, color: Colors.blueGrey.shade300),
          ],
        ),
      ),
    );
  }
}
