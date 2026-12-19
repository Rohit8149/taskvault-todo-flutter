import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';

/// Central application state managing private user authentication, tasks, overview counts, and profile.
class AppState extends ChangeNotifier {
  AppState({ApiClient? apiClient}) {
    _api = apiClient ??
        ApiClient(
          baseUrl: ApiConfig.defaultBaseUrl,
          onUnauthorized: _handleUnauthorized,
        );
  }

  static const _tokenPrefKey = 'taskvault_mobile_jwt';
  static const _apiUrlPrefKey = 'taskvault_mobile_api_url';
  static const _themePrefKey = 'taskvault_mobile_theme';

  late final ApiClient _api;

  UserModel? _user;
  List<TaskModel> _tasks = const [];
  TaskCounts _counts = const TaskCounts();
  List<String> _categories = const [];

  String _overview = 'all';
  String _priority = 'all';
  String _category = 'all';
  String _search = '';
  String _sort = 'dueAsc';
  String _themePreference = 'system';

  bool _initializing = true;
  bool _loadingTasks = false;
  String? _errorMessage;

  UserModel? get user => _user;
  List<TaskModel> get tasks => _tasks;
  TaskCounts get counts => _counts;
  List<String> get categories => _categories;
  String get overview => _overview;
  String get priority => _priority;
  String get category => _category;
  String get search => _search;
  String get sort => _sort;
  String get apiBaseUrl => _api.baseUrl;
  String get themePreference => _themePreference;
  bool get initializing => _initializing;
  bool get loadingTasks => _loadingTasks;
  String? get errorMessage => _errorMessage;

  ThemeMode get themeMode {
    switch (_themePreference) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedApi = prefs.getString(_apiUrlPrefKey);
    if (savedApi != null && savedApi.isNotEmpty) {
      _api.updateBaseUrl(ApiConfig.normalizeBaseUrl(savedApi));
    }

    _themePreference = prefs.getString(_themePrefKey) ?? 'system';

    final token = prefs.getString(_tokenPrefKey);
    if (token != null && token.isNotEmpty) {
      _api.setToken(token);
      try {
        final res = await _api.request('GET', '/auth/me');
        _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
        _themePreference = _user!.themePreference;
        await fetchTasks();
      } catch (_) {
        await _clearLocalAuth();
      }
    }

    _initializing = false;
    notifyListeners();
  }

  Future<void> updateApiBaseUrl(String rawUrl) async {
    final normalized = ApiConfig.normalizeBaseUrl(rawUrl);
    _api.updateBaseUrl(normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlPrefKey, normalized);
    notifyListeners();
  }

  Future<void> setThemePreference(String pref) async {
    _themePreference = pref;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themePrefKey, pref);
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await _api.request(
      'POST',
      '/auth/register',
      auth: false,
      body: {'name': name, 'email': email, 'password': password},
    );
    await _applyAuthResponse(res);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final res = await _api.request(
      'POST',
      '/auth/login',
      auth: false,
      body: {'email': email, 'password': password},
    );
    await _applyAuthResponse(res);
  }

  Future<void> logout() async {
    try {
      await _api.request('POST', '/auth/logout');
    } catch (_) {
      // Proceed with local sign-out even if server is offline
    }
    await _clearLocalAuth();
    notifyListeners();
  }

  Future<void> logoutAll() async {
    await _api.request('POST', '/auth/logout-all');
    await _clearLocalAuth();
    notifyListeners();
  }

  Future<void> _applyAuthResponse(Map<String, dynamic> res) async {
    _resetWorkspaceState();
    final token = res['token']?.toString();
    if (token != null && token.isNotEmpty) {
      _api.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenPrefKey, token);
    }
    _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
    _themePreference = _user!.themePreference;
    notifyListeners();
    await fetchTasks();
  }

  void _handleUnauthorized() {
    _clearLocalAuth();
    notifyListeners();
  }

  Future<void> _clearLocalAuth() async {
    _api.setToken(null);
    _user = null;
    _resetWorkspaceState();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenPrefKey);
  }

  void _resetWorkspaceState() {
    _tasks = const [];
    _counts = const TaskCounts();
    _categories = const [];
    _overview = 'all';
    _priority = 'all';
    _category = 'all';
    _search = '';
    _sort = 'dueAsc';
    _errorMessage = null;
  }

  void setOverview(String value) {
    _overview = value;
    fetchTasks();
  }

  void setPriority(String value) {
    _priority = value;
    fetchTasks();
  }

  void setCategory(String value) {
    _category = value;
    fetchTasks();
  }

  void setSearch(String value) {
    _search = value;
    fetchTasks();
  }

  void setSort(String value) {
    _sort = value;
    fetchTasks();
  }

  Future<void> fetchTasks() async {
    if (_user == null) return;
    _loadingTasks = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.request(
        'GET',
        '/tasks',
        queryParams: {
          'overview': _overview,
          'priority': _priority,
          'category': _category,
          if (_search.trim().isNotEmpty) 'search': _search.trim(),
          'sort': _sort,
        },
      );
      _applyTaskResponse(res);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _loadingTasks = false;
      notifyListeners();
    }
  }

  Future<void> createTask(Map<String, dynamic> payload) async {
    await _api.request('POST', '/tasks', body: payload);
    await fetchTasks();
  }

  Future<void> updateTask(String id, Map<String, dynamic> payload) async {
    await _api.request('PUT', '/tasks/$id', body: payload);
    await fetchTasks();
  }

  Future<void> toggleTask(TaskModel task) async {
    await _api.request('PATCH', '/tasks/${task.id}/toggle');
    await fetchTasks();
  }

  Future<void> togglePin(TaskModel task) async {
    await _api.request(
      'PATCH',
      '/tasks/${task.id}',
      body: {'isPinned': !task.isPinned},
    );
    await fetchTasks();
  }

  Future<void> toggleSubtask(String taskId, String subtaskId) async {
    final res = await _api.request(
      'PATCH',
      '/tasks/$taskId/subtasks/$subtaskId/toggle',
    );
    final updated = TaskModel.fromJson(res['task'] as Map<String, dynamic>);
    _tasks = _tasks.map((t) => t.id == taskId ? updated : t).toList();
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    await _api.request('DELETE', '/tasks/$id');
    await fetchTasks();
  }

  Future<int> clearCompleted() async {
    final res = await _api.request('DELETE', '/tasks/completed');
    final deleted = (res['deletedCount'] as num?)?.toInt() ?? 0;
    await fetchTasks();
    return deleted;
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required String bio,
    required int dailyGoal,
    required String themePreference,
  }) async {
    final res = await _api.request(
      'PUT',
      '/profile',
      body: {
        'name': name,
        'email': email,
        'bio': bio,
        'dailyGoal': dailyGoal,
        'themePreference': themePreference,
      },
    );
    _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
    await setThemePreference(_user!.themePreference);
    notifyListeners();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await _api.request(
      'PUT',
      '/profile/password',
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
    final token = res['token']?.toString();
    if (token != null && token.isNotEmpty) {
      _api.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenPrefKey, token);
    }
    _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
    notifyListeners();
  }

  void _applyTaskResponse(Map<String, dynamic> res) {
    final rawTasks = (res['tasks'] as List<dynamic>?) ?? const [];
    _tasks = rawTasks
        .whereType<Map<String, dynamic>>()
        .map(TaskModel.fromJson)
        .toList();

    if (res['counts'] is Map<String, dynamic>) {
      _counts = TaskCounts.fromJson(res['counts'] as Map<String, dynamic>);
    }

    final rawCats = (res['categories'] as List<dynamic>?) ?? const [];
    _categories = rawCats.map((e) => e.toString()).toList();
  }
}
