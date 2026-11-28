import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/area_hierarchy_data.dart';
import '../models/audit_models.dart';

class StorageService {
  static const _keyAudits = 'auditoria5s_audits_v1';
  static const _keyTemplates = 'auditoria5s_templates_v1';
  static const _keyTasks = 'auditoria5s_tasks_v1';
  static const _keyReminders = 'auditoria5s_reminders_v1';
  static const _keyCustomCategories = 'auditoria5s_custom_categories_v1';
  static const _keyInboxTopics = 'auditoria5s_inbox_topics_v1';
  static const _keyAuditorName = 'auditoria5s_auditor_name';
  static const _keyApiKey = 'auditoria5s_ai_api_key';
  static const _keyApiProvider = 'auditoria5s_ai_provider';

  Future<List<AuditRecord>> loadAudits() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyAudits);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => AuditRecord.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveAudits(List<AuditRecord> audits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyAudits, jsonEncode(audits.map((e) => e.toJson()).toList()));
  }

  Future<List<AuditTemplate>> loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyTemplates);
    if (raw == null) return defaultTemplates();
    final list = jsonDecode(raw) as List<dynamic>;
    final loaded = list
        .map((e) => AuditTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
    return loaded.isEmpty ? defaultTemplates() : loaded;
  }

  Future<void> saveTemplates(List<AuditTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyTemplates, jsonEncode(templates.map((e) => e.toJson()).toList()));
  }

  Future<List<ActionTask>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyTasks);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ActionTask.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTasks(List<ActionTask> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyTasks, jsonEncode(tasks.map((e) => e.toJson()).toList()));
  }

  Future<List<AuditReminder>> loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyReminders);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => AuditReminder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveReminders(List<AuditReminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _keyReminders, jsonEncode(reminders.map((e) => e.toJson()).toList()));
  }

  Future<List<OrgCategory>> loadCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCustomCategories);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => OrgCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveCustomCategories(List<OrgCategory> categories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyCustomCategories,
      jsonEncode(categories.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<QuestionTopic>> loadInboxTopics() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyInboxTopics);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => QuestionTopic.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveInboxTopics(List<QuestionTopic> topics) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyInboxTopics,
      jsonEncode(topics.map((e) => e.toJson()).toList()),
    );
  }

  Future<Map<String, String>> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'auditorName': prefs.getString(_keyAuditorName) ?? 'Auditor 5S',
      'apiKey': prefs.getString(_keyApiKey) ?? '',
      'apiProvider': prefs.getString(_keyApiProvider) ?? 'openai',
    };
  }

  Future<void> saveSettings({
    required String auditorName,
    required String apiKey,
    required String apiProvider,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAuditorName, auditorName);
    await prefs.setString(_keyApiKey, apiKey);
    await prefs.setString(_keyApiProvider, apiProvider);
  }
}
