"""Static contract checks; cannot replace real iOS/Android link and privacy audit."""

import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]


class LegalLinksSourceTests(unittest.TestCase):
    def test_offline_privacy_summary_is_discoverable_in_mobile_and_legacy(self):
        page = (ROOT / "lib/features/legal/presentation/legal_info_page.dart").read_text()
        # The addresses and the opener are shared with the Moments privacy
        # page, so they live in one file.
        links = (ROOT / "lib/features/legal/presentation/legal_links.dart").read_text()
        gentle = (ROOT / "lib/features/gentle_activities/presentation/gentle_home_page.dart").read_text()
        legacy = (ROOT / "lib/features/home/presentation/widgets/setting_modal.dart").read_text()
        for x in ("app-privacy/", "privacy-choices/", "terms/", "safety/", "support/"):
            self.assertIn(x, links)
        for x in ("legalPrivacyUrl", "legalPrivacyChoicesUrl", "legalTermsUrl",
                  "legalSafetyUrl", "legalSupportUrl"):
            self.assertIn(x, page)
        # The visible words live in the English ARB; the pages use the keys.
        english = json.loads(
            (ROOT / "lib/l10n/arb/app_en.arb").read_text(encoding="utf-8"))
        self.assertEqual(english["commonPrivacyTermsSupport"],
                         "Privacy, terms and support")
        for src in (gentle, legacy):
            self.assertIn("LegalInfoPage", src)
            self.assertIn("l10n.commonPrivacyTermsSupport", src)
        self.assertIn("https://dementiaactivities.games/", links)
        self.assertIn("Clipboard.setData", links)
        self.assertIn("LaunchMode.externalApplication", links)
        self.assertIn("l10n.legalBuiltInPictures", page)
        self.assertTrue(english["legalBuiltInPictures"].endswith(
            "choosing any personal photographs."))

    def test_external_browsing_only_after_explicit_tap(self):
        page = (ROOT / "lib/features/legal/presentation/legal_info_page.dart").read_text()
        links = (ROOT / "lib/features/legal/presentation/legal_links.dart").read_text()
        self.assertIn("onPressed: () => unawaited(openLegalLink(context, url))", page)
        self.assertNotIn("initState()", page)
        self.assertNotIn("Firebase", page)
        self.assertNotIn("initState()", links)
        self.assertNotIn("Firebase", links)
        # The Moments privacy page opens a link only from a row's tap and
        # does nothing when it is built.
        moments = (ROOT / "lib/features/gentle_activities/presentation/moments_carer_info_pages.dart").read_text()
        privacy = moments.split("class MomentsPrivacyPage", 1)[1].split("\nclass ", 1)[0]
        self.assertIn("extends StatelessWidget", privacy)
        self.assertIn("onTap: () => unawaited(openLegalLink(", privacy)

    def test_link_dependency_present_and_candidate_not_marked_approved(self):
        pubspec = (ROOT / "pubspec.yaml").read_text()
        release = (ROOT / "docs/release/1.3.0.md").read_text()
        self.assertIn("url_launcher:", pubspec)
        self.assertIn("Data Not Collected", release)
        self.assertIn("Firebase", release)
        self.assertIn("not", release.lower())
        self.assertIn("legal review", release.lower())


if __name__ == "__main__":
    unittest.main()
