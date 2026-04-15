import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';

class RecruiterProfileScreen extends StatefulWidget {
  const RecruiterProfileScreen({super.key});
  @override
  State<RecruiterProfileScreen> createState() => _RecruiterProfileScreenState();
}

class _RecruiterProfileScreenState extends State<RecruiterProfileScreen> {
  final _apiService = ApiService();

  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  bool _editMode = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _companyCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _companyCtrl = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _companyCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final profile = await _apiService.getProfile();
      if (mounted) {
        setState(() {
          _profile = profile;
          _nameCtrl.text = profile['name'] ?? '';
          _companyCtrl.text = profile['meta']?['company'] ?? '';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await _apiService.updateProfile(
        name: _nameCtrl.text.trim(),
        company: _companyCtrl.text.trim(),
      );
      if (mounted) {
        setState(() => _editMode = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated ✓'), backgroundColor: Colors.green),
        );
        _loadProfile();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (!_editMode && _profile != null)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit Profile',
              onPressed: () => setState(() => _editMode = true),
            ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avatar
                      Center(
                        child: CircleAvatar(
                          radius: 44,
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          child: Text(
                            (_profile?['name'] ?? 'R')[0].toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          _profile?['email'] ?? '',
                          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey[600]),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Chip(
                          label: const Text('Recruiter'),
                          backgroundColor: Colors.indigo.withValues(alpha: 0.1),
                          labelStyle: TextStyle(color: Colors.indigo.shade400, fontWeight: FontWeight.w600),
                          side: BorderSide.none,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Name
                      TextField(
                        controller: _nameCtrl,
                        enabled: _editMode,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: !_editMode,
                          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Company
                      TextField(
                        controller: _companyCtrl,
                        enabled: _editMode,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                        decoration: InputDecoration(
                          labelText: 'Company Name',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: !_editMode,
                          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                      ),

                      if (!_editMode) ...[
                        const SizedBox(height: 24),
                        Text('Stats', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        _statTile(Icons.work_outline, 'Role', 'Recruiter'),
                        _statTile(Icons.business, 'Company', _profile?['meta']?['company'] ?? 'N/A'),
                      ],

                      const SizedBox(height: 32),
                      if (_editMode)
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() => _editMode = false),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSaving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : const Text('Save Changes'),
                            ),
                          ),
                        ]),
                    ],
                  ),
                ),
    );
  }

  Widget _statTile(IconData icon, String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).primaryColor),
      title: Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off, size: 60, color: Colors.red[200]),
          const SizedBox(height: 16),
          const Text('Could not load profile'),
          const SizedBox(height: 12),
          ElevatedButton.icon(onPressed: _loadProfile, icon: const Icon(Icons.refresh), label: const Text('Retry')),
        ],
      ),
    );
  }
}
