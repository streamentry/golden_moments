"""Source-level guard for the network boundary (GM-028).

The app has no account, no photo backend and no third-party analytics. Its
only network code is the vendored usage statistics client in
`packages/runlumi_telemetry`, started through `lib/features/telemetry/` (see
docs/specs/telemetry.md). This test pins that: no other Dart code in `lib/` or
`packages/` may use the network, and nothing in the content of a photo, note
or answer can reach the client because only that feature may import it.

This reads source and manifests. It is NOT a runtime traffic capture and does
not prove what a native binary transmits: merged Android manifests and linked
iOS pods are only visible in a built app. A failure here means a
network-capable path changed and needs a conscious privacy decision plus an
update to docs/release/network-privacy-audit.md.
"""

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIB = ROOT / 'lib'
PACKAGES = ROOT / 'packages'
TELEMETRY_PACKAGE = 'packages/runlumi_telemetry'
TELEMETRY_FEATURE = 'lib/features/telemetry/'

NETWORK_IMPORT = re.compile(
    r"import\s+'package:(http|cached_network_image|dio|firebase_[a-z_]+)/")
NETWORK_IO = re.compile(
    r'InternetAddress\.lookup|HttpClient\(|Socket\.connect|WebSocket\.connect|RawSocket')
EXPECTED_URLS = {
    # Explicit user-initiated share text, opened through the OS share sheet.
    # The Play link is also where "Rate Golden Moments" goes on Android.
    'https://play.google.com/store/apps/details',
    'https://apps.apple.com/app/id$appStoreId',
    # Opened only after "Rate Golden Moments" is tapped on the Help page.
    'https://apps.apple.com/app/id$appStoreId?action=write-review',
    # Shown as copyable text on the Help page; the app never opens them
    # (lib/shared/utils/support_info.dart, test/support_info_test.dart).
    'https://dementiaactivities.games/help/',
    'https://dementiaactivities.games/app-privacy/',
    'https://dementiaactivities.games/terms/',
    # Base of the pages LegalInfoPage opens in the browser, only after a tap.
    'https://dementiaactivities.games/',
}


def dart_files():
    for path in sorted(LIB.rglob('*.dart')):
        rel = path.relative_to(ROOT).as_posix()
        if '/l10n/gen/' not in rel:
            yield rel, path.read_text(encoding='utf-8')


def package_files():
    """Dart files of vendored packages, as (relative path, text)."""
    for path in sorted(PACKAGES.rglob('*.dart')):
        rel = path.relative_to(ROOT).as_posix()
        if '/.dart_tool/' not in rel and '/build/' not in rel:
            yield rel, path.read_text(encoding='utf-8')


def code_lines(text):
    return [line for line in text.splitlines()
            if not line.lstrip().startswith('//')]


class NetworkBoundaryTests(unittest.TestCase):
    def test_no_dart_code_imports_a_network_package(self):
        importers = {rel for rel, text in dart_files()
                     if NETWORK_IMPORT.search(text)}
        self.assertEqual(importers, set())

    def test_no_dart_code_opens_a_connection(self):
        users = {rel for rel, text in dart_files()
                 if NETWORK_IO.search('\n'.join(code_lines(text)))}
        self.assertEqual(users, set())

    def test_only_the_telemetry_client_package_uses_the_network(self):
        importers = {rel for rel, text in package_files()
                     if NETWORK_IMPORT.search(text)}
        self.assertTrue(importers, 'the telemetry client should use http')
        self.assertTrue(
            all(rel.startswith(TELEMETRY_PACKAGE + '/') for rel in importers),
            importers)
        packages = {p.name for p in PACKAGES.iterdir() if p.is_dir()}
        self.assertEqual(packages, {'runlumi_telemetry'})
        for rel, text in package_files():
            with self.subTest(file=rel):
                self.assertFalse(
                    NETWORK_IO.search('\n'.join(code_lines(text))))
                self.assertNotIn('firebase', text.lower())

    def test_telemetry_client_package_declares_only_expected_dependencies(self):
        pubspec = (ROOT / TELEMETRY_PACKAGE / 'pubspec.yaml').read_text()
        deps = set(re.findall(
            r'^  ([a-z_]+):', pubspec.split('dev_dependencies')[0], re.M))
        deps -= {'flutter', 'sdk'}
        # The client talks HTTPS with `http` and seals events with
        # `pointycastle`; no analytics or advertising package.
        self.assertTrue(deps <= {'http', 'pointycastle', 'crypto', 'meta',
                                 'shared_preferences', 'path_provider'}, deps)
        self.assertIn('http', deps)

    def test_only_the_telemetry_feature_imports_the_client(self):
        importers = {
            rel for rel, text in dart_files()
            if re.search(r"package:runlumi_telemetry/", text)
            and not rel.startswith(TELEMETRY_FEATURE)}
        self.assertEqual(importers, set())

    def test_the_client_is_a_path_dependency_not_a_hosted_one(self):
        pubspec = (ROOT / 'pubspec.yaml').read_text()
        self.assertRegex(
            pubspec,
            r'runlumi_telemetry:\n\s+path: packages/runlumi_telemetry')
        lock = (ROOT / 'pubspec.lock').read_text()
        self.assertRegex(
            lock, r'runlumi_telemetry:\n(?:.*\n)*?\s+source: path')

    def test_the_remote_pack_downloader_stays_removed(self):
        names = [p.relative_to(ROOT).as_posix() for p in LIB.rglob('*.dart')]
        banned = ('download_manager', 'http_client_service',
                  'long_term_image_cache', 'connectivity_service',
                  'json_cache_service')
        self.assertEqual(
            [n for n in names if any(b in n for b in banned)], [])
        for rel, text in dart_files():
            with self.subTest(file=rel):
                body = '\n'.join(code_lines(text))
                self.assertNotIn('downloadPack(', body)
                self.assertNotIn('raw.githubusercontent.com', body)

    def test_firebase_stays_removed_everywhere_it_could_collect(self):
        # Removed by maintainer decision; bringing any analytics or crash SDK
        # back needs a privacy decision first (see WORKBOARD.md).
        for rel in ('pubspec.yaml', 'pubspec.lock',
                    'android/build.gradle', 'android/app/build.gradle',
                    'android/app/src/main/AndroidManifest.xml',
                    'ios/Runner/Info.plist',
                    'ios/Runner.xcodeproj/project.pbxproj'):
            with self.subTest(file=rel):
                text = (ROOT / rel).read_text().lower()
                for needle in ('firebase', 'crashlytics', 'google-services',
                               'googleservice-info', 'com.google.gms'):
                    self.assertNotIn(needle, text)
        for rel in ('android/app/google-services.json',
                    'ios/Runner/GoogleService-Info.plist'):
            self.assertFalse((ROOT / rel).exists(), rel)
        # Native lock files decide what an iOS build links. Regenerated on a
        # Mac after the removal; any SwiftPM pin that returns must not be an
        # analytics or crash SDK.
        locks = [ROOT / 'ios/Podfile.lock',
                 *ROOT.glob('ios/**/swiftpm/Package.resolved')]
        for path in locks:
            with self.subTest(file=path.relative_to(ROOT).as_posix()):
                text = path.read_text().lower()
                for needle in ('firebase', 'crashlytics', 'googleappmeasurement',
                               'google-app-measurement', 'nanopb',
                               'googleutilities', 'googledatatransport'):
                    self.assertNotIn(needle, text)
        for rel, text in dart_files():
            with self.subTest(file=rel):
                body = '\n'.join(code_lines(text)).lower()
                self.assertNotIn('firebase', body)
                self.assertNotIn('initializeapp(', body)

    def test_hard_coded_urls_are_known_user_initiated_links(self):
        found = set()
        for _, text in dart_files():
            for line in code_lines(text):
                found.update(re.findall(r"https?://[^'\"\s)]+", line))
        self.assertEqual(found, EXPECTED_URLS)

    def test_android_manifest_requests_no_sensitive_access(self):
        manifest = (ROOT / 'android/app/src/main/AndroidManifest.xml').read_text()
        permissions = set(re.findall(r'uses-permission[^>]*android:name="([^"]+)"', manifest))
        forbidden = {
            'android.permission.CAMERA', 'android.permission.RECORD_AUDIO',
            'android.permission.ACCESS_FINE_LOCATION',
            'android.permission.ACCESS_COARSE_LOCATION',
            'android.permission.READ_CONTACTS',
            'android.permission.READ_EXTERNAL_STORAGE',
            'android.permission.READ_MEDIA_IMAGES',
            'android.permission.POST_NOTIFICATIONS',
        }
        self.assertEqual(permissions & forbidden, set())
        # INTERNET is declared for the anonymous usage statistics only
        # (docs/specs/telemetry.md); anything else needs a new decision.
        self.assertEqual(permissions, {'android.permission.INTERNET'})
        self.assertNotIn('ACCESS_NETWORK_STATE', manifest)

    def test_ios_plist_asks_only_for_the_picker(self):
        plist = (ROOT / 'ios/Runner/Info.plist').read_text()
        usage_keys = set(re.findall(r'<key>(NS\w+UsageDescription)</key>', plist))
        self.assertEqual(usage_keys, {'NSPhotoLibraryUsageDescription'})
        self.assertNotIn('NSUserTrackingUsageDescription', plist)
        self.assertNotIn('NSPhotoLibraryAddUsageDescription', plist)


if __name__ == '__main__':
    unittest.main()
