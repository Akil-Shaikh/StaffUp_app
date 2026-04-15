import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../../services/api_config.dart';
import '../auth/register_screen.dart' show kJobCategories;

class RecruiterCreateJobScreen extends StatefulWidget {
  const RecruiterCreateJobScreen({super.key});
  @override
  State<RecruiterCreateJobScreen> createState() =>
      _RecruiterCreateJobScreenState();
}

class _RecruiterCreateJobScreenState extends State<RecruiterCreateJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _requirementsCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _salaryCtrl = TextEditingController();
  final _slotsCtrl = TextEditingController(text: '1');

  String? _selectedDept;
  bool _isLoading = false;
  bool _isVerified = false;

  @override
  void initState() {
    super.initState();
    _checkVerification();
  }

  Future<void> _checkVerification() async {
    try {
      final profile = await ApiService().getProfile();
      if (mounted) setState(() => _isVerified = profile['isVerified'] == true);
    } catch (_) {
       if (mounted) setState(() => _isVerified = true); // Fallback to allow if profile fails to load, though backend will block
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descriptionCtrl.dispose();
    _requirementsCtrl.dispose();
    _locationCtrl.dispose();
    _salaryCtrl.dispose();
    _slotsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification Required: Your recruiter account must be verified by an admin before you can post jobs.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedDept == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a department category.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final headers = await ApiConfig.getHeaders();
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/recruit/create'),
        headers: headers,
        body: jsonEncode({
          'title': _titleCtrl.text.trim(),
          'dept': _selectedDept,
          'description': _descriptionCtrl.text.trim(),
          // requirements field in DB is String, not array
          'requirements': _requirementsCtrl.text.trim(),
          'location': _locationCtrl.text.trim(),
          // salary field in DB is Number
          'salary': double.tryParse(_salaryCtrl.text.trim()) ?? 0,
          'slots': {
            'total': int.tryParse(_slotsCtrl.text.trim()) ?? 1,
          },
        }),
      );

      ApiConfig.processResponse(response); // throws on error

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job posted successfully! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // pass true to signal dashboard to refresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to post job: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Create Job Post',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: ElevatedButton(
              onPressed: (_isLoading || !_isVerified) ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Post Job',
                      style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Section 1: Basic Info ──────────────────────────────────
              _buildSection(
                icon: Icons.work_outline,
                title: 'Basic Info',
                child: Column(children: [
                  _buildField(
                    controller: _titleCtrl,
                    label: 'Job Title',
                    hint: 'e.g. Senior Flutter Developer',
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Job title is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _buildField(
                    controller: _locationCtrl,
                    label: 'Location',
                    hint: 'e.g. Remote, New York, London',
                    prefixIcon: Icons.location_on_outlined,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Location is required' : null,
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(
                      child: _buildField(
                        controller: _salaryCtrl,
                        label: 'Salary (annual, \$)',
                        hint: '75000',
                        prefixIcon: Icons.attach_money,
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (double.tryParse(v) == null) {
                            return 'Enter a number';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 90,
                      child: _buildField(
                        controller: _slotsCtrl,
                        label: 'Slots',
                        hint: '1',
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          final parsed = int.tryParse(v);
                          if (parsed == null) return 'Integer only';
                          if (parsed <= 0) return 'Must be > 0';
                          return null;
                        },
                      ),
                    ),
                  ]),
                ]),
              ),

              const SizedBox(height: 20),

              // ── Section 2: Department ──────────────────────────────────
              _buildSection(
                icon: Icons.category_outlined,
                title: 'Department',
                subtitle: 'Candidates filter their feed by department',
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: kJobCategories.map((cat) {
                    final sel = _selectedDept == cat;
                    return GestureDetector(
                      onTap: () => setState(
                          () => _selectedDept = sel ? null : cat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: sel ? primary : Colors.white,
                          border: Border.all(
                              color: sel ? primary : Colors.grey.shade300,
                              width: 1.5),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: sel
                              ? [
                                  BoxShadow(
                                      color: primary.withValues(alpha: 0.2),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2))
                                ]
                              : [],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (sel) ...[
                              const Icon(Icons.check_circle,
                                  size: 16, color: Colors.white),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              cat,
                              style: TextStyle(
                                color: sel ? Colors.white : Colors.grey[700],
                                fontWeight: sel
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 20),

              // ── Section 3: Description & Requirements ─────────────────
              _buildSection(
                icon: Icons.description_outlined,
                title: 'Details',
                child: Column(children: [
                  _buildField(
                    controller: _descriptionCtrl,
                    label: 'Job Description',
                    hint:
                        'Describe the role, responsibilities, team culture...',
                    maxLines: 5,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Description is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _buildField(
                    controller: _requirementsCtrl,
                    label: 'Requirements',
                    hint:
                        'List key skills and qualifications for this role...',
                    maxLines: 4,
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Requirements are required' : null,
                  ),
                ]),
              ),

              const SizedBox(height: 32),

              // ── Submit button (also in app bar, but visible at bottom) ─
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.rocket_launch_outlined),
                  label: Text(
                    _isLoading ? 'Posting...' : 'Post Job Now',
                    style: GoogleFonts.inter(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Reusable section card ──────────────────────────────────────────────────
  Widget _buildSection({
    required IconData icon,
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Text(title,
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold, fontSize: 15)),
          ]),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle,
                style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // ── Reusable text field ────────────────────────────────────────────────────
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? prefixIcon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 20, color: Colors.grey[500])
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
