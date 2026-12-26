"""A release build must carry the usage statistics config (docs/specs/telemetry.md).

Without it the app silently sends nothing while the store listing says it
sends anonymous usage statistics. The guards fail the build loudly instead.
These tests run the real wrapper script with fake input, so no secret is used
and no build starts.
"""

import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / 'scripts/release_build.sh'
# Test values only: a 32-byte base64url key made of the bytes 0..31.
GOOD = {
    'TELEMETRY_ENDPOINT': 'https://telemetry.example.test',
    'TELEMETRY_KEY': 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8',
    'TELEMETRY_KID': 'v1',
}


def run(target='android', env=None, path_extra=None):
    base = {'PATH': '/usr/bin:/bin'}
    if path_extra:
        base['PATH'] = f'{path_extra}:{base["PATH"]}'
    base.update(env or {})
    return subprocess.run(
        ['/bin/bash', str(SCRIPT), target], env=base, cwd=ROOT,
        capture_output=True, text=True, timeout=60)


class ReleaseBuildScriptTests(unittest.TestCase):
    def test_fails_when_a_value_is_missing(self):
        for name in GOOD:
            with self.subTest(missing=name):
                env = {k: v for k, v in GOOD.items() if k != name}
                result = run(env=env)
                self.assertEqual(result.returncode, 1)
                self.assertIn(name, result.stderr)

    def test_fails_on_malformed_values_without_echoing_them(self):
        bad = {
            'TELEMETRY_ENDPOINT': 'http://telemetry.example.test',
            'TELEMETRY_KEY': 'not-a-key',
            'TELEMETRY_KID': 'has space',
        }
        for name, value in bad.items():
            with self.subTest(bad=name):
                result = run(env={**GOOD, name: value})
                self.assertEqual(result.returncode, 1)
                self.assertNotIn(value, result.stdout + result.stderr)

    def test_unknown_target_is_a_usage_error(self):
        self.assertEqual(run(target='web', env=GOOD).returncode, 2)

    def test_good_values_reach_flutter_through_a_private_file_only(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        fake = Path(tmp.name)
        flutter = fake / 'flutter'
        flutter.write_text(
            '#!/bin/sh\n'
            'for a in "$@"; do case "$a" in\n'
            '  --dart-define-from-file=*) f="${a#*=}"; '
            # GNU stat first: on Linux `stat -f` succeeds and prints filesystem info.
            'echo "mode=$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f")"; '
            'grep -c TELEMETRY_KID "$f" ;; esac; done\n'
            'echo "args=$*" | sed "s/=.*telemetry.*//" >&2\n')
        flutter.chmod(0o755)
        result = run(env=GOOD, path_extra=str(fake))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('mode=600', result.stdout)
        self.assertIn('1', result.stdout.splitlines()[-1])
        # No value appears on the command line or in output.
        for value in GOOD.values():
            self.assertNotIn(value, result.stdout + result.stderr)
        self.assertIn('--release', result.stderr)
        self.assertIn('--flavor production', result.stderr)

    def test_ios_store_builds_carry_the_redesign_and_android_does_not(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        flutter = Path(tmp.name) / 'flutter'
        flutter.write_text('#!/bin/sh\necho "$*"\n')
        flutter.chmod(0o755)
        for target, carried in (('ipa', True), ('ios-config', True),
                                ('android', False)):
            with self.subTest(target=target):
                result = run(target, env=GOOD, path_extra=tmp.name)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(
                    '--dart-define=GM_REDESIGN=true' in result.stdout, carried)

    def test_script_never_prints_the_values(self):
        text = SCRIPT.read_text()
        for line in text.splitlines():
            if re.match(r'\s*(echo|printf)\b', line) and 'defines' not in line:
                self.assertNotRegex(line, r'\$\{?(endpoint|key|kid)\b', line)


class NativeGuardTests(unittest.TestCase):
    def test_gradle_fails_a_release_without_the_config(self):
        text = (ROOT / 'android/app/build.gradle').read_text()
        self.assertIn('taskGraph.whenReady', text)
        for name in ('TELEMETRY_ENDPOINT', 'TELEMETRY_KEY', 'TELEMETRY_KID'):
            self.assertIn(name, text)
        self.assertIn('throw new GradleException', text)
        self.assertIn('GM_ALLOW_RELEASE_WITHOUT_TELEMETRY', text)
        self.assertNotRegex(text, r'println\([^)]*(KEY|key)')

    def test_xcode_run_script_fails_a_release_without_the_config(self):
        text = (ROOT / 'ios/Runner.xcodeproj/project.pbxproj').read_text()
        guard = text.index('Release build without usage statistics config')
        # The check sits in the phase that builds Flutter, before it runs.
        backend = text.index('xcode_backend.sh', guard)
        self.assertTrue(text[backend:].startswith(
            'xcode_backend.sh\\" build'))
        self.assertIn('[ \\"$CONFIGURATION\\" = \\"Release\\" ]', text)
        self.assertIn('GM_ALLOW_RELEASE_WITHOUT_TELEMETRY', text)
        self.assertIn('exit 1', text)


if __name__ == '__main__':
    unittest.main()
