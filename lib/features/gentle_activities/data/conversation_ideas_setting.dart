import 'package:shared_preferences/shared_preferences.dart';

/// Whether play shows the "Conversation idea" box (Moments redesign).
///
/// On unless a carer turns it off in the carer area. Saved on this device
/// only, under its own key, so no existing saved data changes. Reading and
/// writing never throw: when the value cannot be read the box stays on.
class ConversationIdeasStore {
  const new();

  static const storageKey = 'moments_conversation_ideas_v1';

  Future<bool> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(storageKey) ?? true;
    } on Object {
      return true;
    }
  }

  /// Returns false when the choice could not be saved.
  Future<bool> save({required bool enabled}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setBool(storageKey, enabled);
    } on Object {
      return false;
    }
  }
}
