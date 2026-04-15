import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class ApiService {
  // All requests go through ApiConfig which fetches the live Firebase ID token
  // and sends it as x-auth-token — exactly what the backend middleware expects.

  Future<Map<String, dynamic>> login(String email, String password) async {
    // NOTE: Login is handled entirely by AuthService (Firebase + /auth/signin).
    // This method is kept as a safety stub; should not be called directly.
    throw UnimplementedError('Use AuthService.login() instead');
  }

  // ─── Candidate ───────────────────────────────────────────────────────────

  /// Job feed: vacancies not yet applied to (GET /candidate/feed)
  Future<List<dynamic>> getJobs() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/candidate/feed'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load jobs (${response.statusCode}): ${response.body}');
  }

  /// Candidate's own application history (GET /candidate/my-history)
  Future<List<dynamic>> getApplications() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/candidate/my-history'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load applications (${response.statusCode}): ${response.body}');
  }

  // ─── Recruiter ────────────────────────────────────────────────────────────

  /// Recruiter's own postings (GET /recruit/posted)
  Future<List<dynamic>> getRecruiterJobs() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/recruit'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load your jobs (${response.statusCode}): ${response.body}');
  }

  /// Post a new vacancy (POST /recruit/create)
  Future<Map<String, dynamic>> createJob(Map<String, dynamic> jobData) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/recruit/create'),
      headers: headers,
      body: jsonEncode(jobData),
    );
    return ApiConfig.processResponse(response);
  }

  // ─── Profile ──────────────────────────────────────────────────────────────

  /// Fetch current user's profile (GET /auth/profile)
  Future<Map<String, dynamic>> getProfile() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/auth/profile'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load profile (${response.statusCode}): ${response.body}');
  }

  /// Update current user's profile (PUT /auth/profile) — supports optional resume file
  Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? company,
    String? experience,
    List<String>? preferredJobTypes,
    String? resumePath,
  }) async {
    final headers = await ApiConfig.getHeaders();
    // Remove Content-Type so multipart sets its own boundary
    headers.remove('Content-Type');

    final request = http.MultipartRequest(
      'PUT',
      Uri.parse('${ApiConfig.baseUrl}/auth/profile'),
    );
    request.headers.addAll(headers);

    if (name != null) request.fields['name'] = name;
    if (company != null) request.fields['company'] = company;
    if (experience != null) request.fields['experience'] = experience;
    if (preferredJobTypes != null) {
      request.fields['preferredJobTypes'] = jsonEncode(preferredJobTypes);
    }
    if (resumePath != null) {
      request.files.add(await http.MultipartFile.fromPath('resume', resumePath));
    }

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    return ApiConfig.processResponse(response);
  }

  // ─── Candidate: single job + apply + interview ─────────────────────────────

  Future<Map<String, dynamic>> getJobDetail(String jobId) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/candidate/view/$jobId'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load job (${response.statusCode})');
  }

  Future<Map<String, dynamic>> checkApplied(String jobId) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/candidate/check-applied/$jobId'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('checkApplied failed (${response.statusCode})');
  }

  Future<void> applyToJob({required String jobId, String? resumePath}) async {
    final headers = await ApiConfig.getHeaders();
    headers.remove('Content-Type');
    final request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/candidate/apply'));
    request.headers.addAll(headers);
    request.fields['vacancyId'] = jobId;
    if (resumePath != null) {
      request.files.add(await http.MultipartFile.fromPath('resume', resumePath));
    }
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    ApiConfig.processResponse(response);
  }

  Future<Map<String, dynamic>> getApplicationDetail(String appId) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/candidate/applied/$appId'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load application (${response.statusCode})');
  }

  Future<void> selectInterviewSlot({required String appId, required String selectedSlot}) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/candidate/application/$appId/select-slot'),
      headers: headers,
      body: jsonEncode({'selectedSlot': selectedSlot}),
    );
    ApiConfig.processResponse(response);
  }

  // ─── Recruiter: per-job and application management ─────────────────────────

  Future<Map<String, dynamic>> getRecruiterJobDetail(String jobId) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/recruit/view/$jobId'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load job (${response.statusCode})');
  }

  Future<Map<String, dynamic>> getJobApplications(String jobId) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/recruit/job-applications/$jobId'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load applicants (${response.statusCode})');
  }

  Future<Map<String, dynamic>> updateApplicationStatus(String appId, String status) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/recruit/update-status/$appId'),
      headers: await ApiConfig.getHeaders(),
      body: jsonEncode({'status': status}),
    );
    return ApiConfig.processResponse(response);
  }

  Future<Map<String, dynamic>> getRecruiterApplicationDetail(String appId) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/recruit/details/$appId'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load application (${response.statusCode})');
  }

  Future<void> makeDecision({required String appId, required String decision}) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/recruit/application/$appId/decision'),
      headers: headers,
      body: jsonEncode({'decision': decision}),
    );
    ApiConfig.processResponse(response);
  }

  Future<void> scheduleInterview({required String appId, required List<String> interviewSlots}) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/recruit/application/$appId/schedule'),
      headers: headers,
      body: jsonEncode({'interviewSlots': interviewSlots}),
    );
    ApiConfig.processResponse(response);
  }

  Future<void> closeJob(String jobId, {bool dropHired = false}) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/recruit/close-job/$jobId'),
      headers: headers,
      body: jsonEncode({'dropHired': dropHired}),
    );
    ApiConfig.processResponse(response);
  }

  Future<void> updateJob(String jobId, Map<String, dynamic> updates) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/recruit/update-job/$jobId'),
      headers: headers,
      body: jsonEncode(updates),
    );
    ApiConfig.processResponse(response);
  }

  // ─── Admin ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAdminStats() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/admin/stats'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load admin stats');
  }

  Future<List<dynamic>> getAdminUsers() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/admin/users'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load users database');
  }

  Future<List<dynamic>> getAdminJobs() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/admin/jobs'), headers: headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load job registry');
  }

  Future<void> updateUserBlockStatus(String userId, bool isBlocked, String reason) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/user/$userId/block'),
      headers: headers,
      body: jsonEncode({
        'isBlocked': isBlocked,
        'blockReason': reason,
      }),
    );
    ApiConfig.processResponse(response);
  }

  Future<void> updateUserVerificationStatus(String userId, bool isVerified) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/user/$userId/verify'),
      headers: headers,
      body: jsonEncode({'isVerified': isVerified}),
    );
    ApiConfig.processResponse(response);
  }

  Future<void> blockJob(String jobId, String reason) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/job/$jobId/block'),
      headers: headers,
      body: jsonEncode({'blockReason': reason}),
    );
    ApiConfig.processResponse(response);
  }

  Future<void> unblockJob(String jobId) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/job/$jobId/unblock'),
      headers: headers,
    );
    ApiConfig.processResponse(response);
  }

  // ─── Notifications ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getNotifications() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/notifications'),
      headers: headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load notifications');
  }

  Future<void> markAllNotificationsRead() async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/notifications/read-all'),
      headers: headers,
    );
    ApiConfig.processResponse(response);
  }

  Future<void> deleteNotification(String id) async {
    final headers = await ApiConfig.getHeaders();
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/notifications/$id'),
      headers: headers,
    );
    ApiConfig.processResponse(response);
  }
}
