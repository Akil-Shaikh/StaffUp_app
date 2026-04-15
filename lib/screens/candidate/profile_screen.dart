import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../services/api_config.dart';
import '../auth/register_screen.dart' show kJobCategories;

class CandidateProfileScreen extends StatefulWidget {
  const CandidateProfileScreen({super.key});
  @override
  State<CandidateProfileScreen> createState() => _CandidateProfileScreenState();
}

class _CandidateProfileScreenState extends State<CandidateProfileScreen> {
  final _apiService = ApiService();

  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  bool _editMode = false;

  // Edit controllers
  late TextEditingController _nameCtrl;
  late TextEditingController _experienceCtrl;
  Set<String> _selectedCategories = {};
  String? _newResumePath;
  String? _newResumeFileName;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _experienceCtrl = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _experienceCtrl.dispose();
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
          _experienceCtrl.text = profile['meta']?['experience']?.toString() ?? '';
          final types = profile['preferredJobTypes'];
          _selectedCategories = types is List
              ? Set<String>.from(types.map((e) => e.toString()))
              : {};
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _pickResume() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (result != null) {
      setState(() {
        _newResumePath = result.files.single.path;
        _newResumeFileName = result.files.single.name;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await _apiService.updateProfile(
        name: _nameCtrl.text.trim(),
        experience: _experienceCtrl.text.trim(),
        preferredJobTypes: _selectedCategories.toList(),
        resumePath: _newResumePath,
      );
      if (mounted) {
        setState(() { _editMode = false; _newResumePath = null; _newResumeFileName = null; });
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
                      // Avatar + name
                      Center(
                        child: CircleAvatar(
                          radius: 44,
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          child: Text(
                            (_profile?['name'] ?? 'U')[0].toUpperCase(),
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
                      const SizedBox(height: 28),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Name field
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

                      // Experience
                      TextField(
                        controller: _experienceCtrl,
                        enabled: _editMode,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                        decoration: InputDecoration(
                          labelText: 'Years of Experience',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: !_editMode,
                          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Preferred Categories
                      Text('Preferred Job Categories',
                          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[700])),
                      const SizedBox(height: 8),
                      _editMode
                          ? Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: kJobCategories.map((cat) {
                                final sel = _selectedCategories.contains(cat);
                                return FilterChip(
                                  label: Text(cat),
                                  selected: sel,
                                  onSelected: (v) => setState(() => v ? _selectedCategories.add(cat) : _selectedCategories.remove(cat)),
                                  selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                                  checkmarkColor: Colors.lightBlue,
                                  labelStyle: TextStyle(
                                    color: sel ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                                    fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                );
                              }).toList(),
                            )
                          : Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _selectedCategories.isEmpty
                                  ? [Chip(label: Text('None selected', style: TextStyle(color: Colors.grey[500])))]
                                  : _selectedCategories.map((cat) => Chip(
                                        label: Text(cat, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                                        backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                        side: BorderSide.none,
                                      )).toList(),
                            ),
                      const SizedBox(height: 20),

                      // Resume
                      if (_editMode) ...[
                        OutlinedButton.icon(
                          onPressed: _pickResume,
                          icon: Icon(
                            _newResumeFileName != null ? Icons.check_circle : Icons.upload_file,
                            color: _newResumeFileName != null ? Colors.green : null,
                          ),
                          label: Text(_newResumeFileName ?? 'Replace Resume (optional)'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.all(14),
                            side: BorderSide(color: _newResumeFileName != null ? Colors.green : Colors.grey),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ] else ...[
                        if (_profile?['resume'] != null && _profile!['resume'].toString().isNotEmpty)
                          InkWell(
                            onTap: () async {
                              final resumePath = _profile!['resume'].toString();
                              final url = Uri.parse('${ApiConfig.baseUrl.replaceAll('/api', '')}$resumePath');
                              final scaffoldMessenger = ScaffoldMessenger.of(context);
                              try {
                                await launchUrl(url, mode: LaunchMode.externalApplication);
                              } catch (e) {
                                scaffoldMessenger.showSnackBar(
                                  SnackBar(content: Text('Could not open resume: $e'), backgroundColor: Colors.red),
                                );
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                border: Border.all(color: Theme.of(context).dividerColor),
                                borderRadius: BorderRadius.circular(12),
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                              ),
                              child: Row(children: [
                                const Icon(Icons.picture_as_pdf, color: Colors.red, size: 28),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  const Text('My Resume', style: TextStyle(fontWeight: FontWeight.w600)),
                                  Text(_profile!['resume'].toString().split('/').last,
                                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                                ])),
                                Icon(Icons.open_in_new, size: 18, color:Colors.blue),
                              ]),
                            ),
                          )
                        else
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.description_outlined, color: Colors.grey),
                            title: const Text('No resume uploaded'),
                            subtitle: Text('Edit your profile to upload one', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                          ),
                      ],
                      const SizedBox(height: 32),

                      // Action buttons in edit mode
                      if (_editMode)
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() { _editMode = false; _newResumePath = null; }),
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
