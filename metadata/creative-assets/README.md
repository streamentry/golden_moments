# App Store banners

Product page header and search results image for iOS 27 and later, made on 2026-12-31
with the Codex `imagegen` skill (built-in `image_gen` mode) from this app's own scene
pictures as style references. No words, so one file serves every language.

| File | Use |
| --- | --- |
| `header-3840x1646.png` | Product page header |
| `search-3840x2560.jpg` | Search results |
| `header-source.png`, `search-source.png` | Images as generated, before upscaling |

Four directions were compared (garden bench, open album, two cards, six cards); the bench
became the header and the two card directions were combined, in two versions, for the search image. The key art of
both sits inside Apple's safe area. These are illustrations, not pictures of the app's screens.

## Header prompt

> Use the imagegen skill in its built-in image_gen mode to make exactly ONE landscape image, the widest aspect ratio you can (target 21:9), highest quality. Match the painting style of the attached reference images: warm, sunlit, finely detailed storybook oil/gouache painting with dappled leaf light, coral roses, cream china and deep natural greens. Dignified and adult, never childish. No people, no hands, no text, no letters, no numbers, no logos, no phones, no user interface, no frame, no border. Opaque, edge to edge.
> Subject: a wide cottage garden in golden late afternoon. Exactly in the centre, under an apple tree, a weathered wooden bench seen from the front with a tray holding ONE cream teapot painted with coral roses and TWO matching cups with a little steam: a place set for two people to sit together. The bench and tea fill the middle third of the picture and nothing important lies outside it. Left and right: soft roses, foxgloves, lavender, a white fence and lawn melting into light, calm enough for overlaid text. Strong depth, one focal point.

References: `assets/images/moments/scene_kitchen.jpg`, `scene_home.jpg`, `interest_teapot.jpg`.

## Search prompt

> Use the imagegen skill in its built-in image_gen mode to make exactly ONE landscape 3:2 image, highest quality and largest size available. Style, light and card designs must match the attached images exactly: warm sunlit storybook oil/gouache, dappled leaf light, dark forest green linen (#1E5A39), cream square cards with softly rounded corners. No people, no hands, no text, no letters, no numbers, no logos, no phone, no interface, no border. Opaque, edge to edge.
> Composition, seen from straight above: in the exact centre two IDENTICAL cream cards side by side, each with the same rose-painted cream teapot, together spanning 52 percent of the image width and each about 38 percent of the image height, with a gentle warm golden glow around the pair. Clearly separated from them and in softer shade, four other cards of the same size lie face up around the edges and are partly cut off by the image border: a coral rose card at far left, a red-striped deckchair card at far right, a loaf of bread card at the top, a garden bench card at the bottom. One loose real rose with leaves in a lower corner. The glowing pair must be unmistakably the subject at thumbnail size.

References: the two earlier search directions (two cards, six cards).
