import 'package:shared_preferences/shared_preferences.dart';

/// Whether play shows the "Conversation idea" box (Moments redesign).
///
/// On unless a carer turns it off in the carer area. Saved on this device
/// only, under its own key, so no existing saved data changes. Reading and
/// writing never throw: when the value cannot be read the box stays on.
class ConversationIdeasStore {
  const new();

  static const storageKey = 'moments_conversation_ideas_v1';

  /// The value last read or saved in this run of the app. A play screen
  /// starts from it, so a box that is off never shows for a moment and then
  /// disappears (which would make the board jump). Home reads the store
  /// when it opens, before any play screen.
  static bool lastKnown = true;

  Future<bool> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return lastKnown = prefs.getBool(storageKey) ?? true;
    } on Object {
      return true;
    }
  }

  /// Returns false when the choice could not be saved.
  Future<bool> save({required bool enabled}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setBool(storageKey, enabled);
      if (saved) lastKnown = enabled;
      return saved;
    } on Object {
      return false;
    }
  }
}
