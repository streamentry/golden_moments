import 'package:shared_preferences/shared_preferences.dart';

/// The last change waiting on each opened storage.
final Expando<Future<void>> _last = Expando();

/// Runs [work], a read followed by a write, after every earlier one has
/// ended, so two quick changes to one record are both kept.
///
/// Returns false when [work] does or when storage fails. What this run of the
/// app shows is then read again from the device, because the plugin already
/// holds the value that was not written.
Future<bool> changePrefsInOrder(
  Future<bool> Function(SharedPreferences prefs) work,
) async {
  final SharedPreferences prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } on Object {
    return false;
  }
  Future<bool> run() async {
    try {
      if (await work(prefs)) return true;
    } on Object {
      // Reported as false below.
    }
    try {
      await prefs.reload();
    } on Object {
      // Nothing more can be done; the caller is told it failed.
    }
    return false;
  }

  final before = _last[prefs];
  final result = before == null ? run() : before.then((_) => run());
  _last[prefs] = result;
  return await result;
}
