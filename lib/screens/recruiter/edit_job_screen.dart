import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../auth/register_screen.dart' show kJobCategories;

class RecruiterEditJobScreen extends StatefulWidget {
  final Map<String, dynamic> job;
  const RecruiterEditJobScreen({super.key, required this.job});
  @override
  State<RecruiterEditJobScreen> createState() => _RecruiterEditJobScreenState();
}

class _RecruiterEditJobScreenState extends State<RecruiterEditJobScreen> {
  final _api = ApiService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _reqCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _salaryCtrl;
  late final TextEditingController _slotsCtrl;
  String? _selectedDept;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final j = widget.job;
    _titleCtrl = TextEditingController(text: j['title'] ?? '');
    _descCtrl = TextEditingController(text: j['description'] ?? '');
    _reqCtrl = TextEditingController(text: j['requirements'] is List ? (j['requirements'] as List).join(', ') : (j['requirements']?.toString() ?? ''));
    _locationCtrl = TextEditingController(text: j['location'] ?? '');
    _salaryCtrl = TextEditingController(text: j['salary']?.toString() ?? '');
    final totalSlots = j['slots']?['total'] ?? 1;
    _slotsCtrl = TextEditingController(text: totalSlots.toString());
    _selectedDept = j['dept'];
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _reqCtrl.dispose();
    _locationCtrl.dispose();
    _salaryCtrl.dispose();
    _slotsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final currentFilled = widget.job['slots']?['filled'] ?? 0;
      final newTotal = int.tryParse(_slotsCtrl.text.trim()) ?? 1;
      if (newTotal < currentFilled) {
        throw Exception('Cannot reduce slots below $currentFilled (already filled)');
      }
      await _api.updateJob(widget.job['_id'], {
        'title': _titleCtrl.text.trim(),
        'dept': _selectedDept,
        'description': _descCtrl.text.trim(),
        'requirements': _reqCtrl.text.trim(),
        'location': _locationCtrl.text.trim(),
        'salary': double.tryParse(_salaryCtrl.text.trim()) ?? 0,
        'slots': {'total': newTotal, 'filled': currentFilled},
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job updated ✓'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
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
        backgroundColor: Theme.of(context).scaffoldBackgroundColor, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        title: Text('Edit Job', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: ElevatedButton(
              onPressed: _isLoading ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Save', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Basic Info ────────────────────────────────────────────────
            _section(icon: Icons.work_outline, title: 'Basic Info', child: Column(children: [
              _field(controller: _titleCtrl, label: 'Job Title', validator: _required),
              const SizedBox(height: 14),
              _field(controller: _locationCtrl, label: 'Location', prefixIcon: Icons.location_on_outlined, validator: _required),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _field(controller: _salaryCtrl, label: 'Salary (\$)', prefixIcon: Icons.attach_money, keyboardType: TextInputType.number, validator: _requiredNum)),
                const SizedBox(width: 12),
                SizedBox(width: 90, child: _field(controller: _slotsCtrl, label: 'Slots', keyboardType: TextInputType.number, validator: _requiredInt)),
              ]),
            ])),
            const SizedBox(height: 20),

            // ── Department ───────────────────────────────────────────────
            _section(icon: Icons.category_outlined, title: 'Department', child: Wrap(
              spacing: 10, runSpacing: 10,
              children: kJobCategories.map((cat) {
                final sel = _selectedDept == cat;
                return GestureDetector(
                  onTap: () => setState(() => _selectedDept = sel ? null : cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? primary : Colors.white,
                      border: Border.all(color: sel ? primary : Colors.grey.shade300, width: 1.5),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (sel) ...[const Icon(Icons.check_circle, size: 16, color: Colors.white), const SizedBox(width: 6)],
                      Text(cat, style: TextStyle(color: sel ? Colors.white : Colors.grey[700], fontWeight: sel ? FontWeight.w600 : FontWeight.normal, fontSize: 13)),
                    ]),
                  ),
                );
              }).toList(),
            )),
            const SizedBox(height: 20),

            // ── Details ──────────────────────────────────────────────────
            _section(icon: Icons.description_outlined, title: 'Details', child: Column(children: [
              _field(controller: _descCtrl, label: 'Description', maxLines: 5, validator: _required),
              const SizedBox(height: 14),
              _field(controller: _reqCtrl, label: 'Requirements', maxLines: 4, validator: _required),
            ])),
            const SizedBox(height: 32),

            SizedBox(width: double.infinity, height: 52, child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 2),
              icon: _isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.save),
              label: Text(_isLoading ? 'Saving...' : 'Save Changes', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
            )),
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }

  String? _required(String? v) => v == null || v.isEmpty ? 'Required' : null;
  String? _requiredNum(String? v) { if (v == null || v.isEmpty) return 'Required'; if (double.tryParse(v) == null) return 'Enter a number'; return null; }
  String? _requiredInt(String? v) { if (v == null || v.isEmpty) return 'Required'; final parsed = int.tryParse(v); if (parsed == null) return 'Integer only'; if (parsed <= 0) return 'Must be > 0'; return null; }

  Widget _section({required IconData icon, required String title, required Widget child}) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
          const SizedBox(width: 8),
          Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15)),
        ]),
        const SizedBox(height: 16),
        child,
      ]),
    );
  }

  Widget _field({required TextEditingController controller, required String label, String? hint, IconData? prefixIcon, int maxLines = 1, TextInputType? keyboardType, String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller, maxLines: maxLines, keyboardType: keyboardType, validator: validator,
      decoration: InputDecoration(
        labelText: label, hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20, color: Colors.grey[500]) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
        filled: true, fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
