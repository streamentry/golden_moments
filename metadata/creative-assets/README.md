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
became the header and the two cards were refined once for the search image. The key art of
both sits inside Apple's safe area. These are illustrations, not pictures of the app's screens.

## Header prompt

> Use the imagegen skill in its built-in image_gen mode to make exactly ONE landscape image, the widest aspect ratio you can (target 21:9), highest quality. Match the painting style of the attached reference images: warm, sunlit, finely detailed storybook oil/gouache painting with dappled leaf light, coral roses, cream china and deep natural greens. Dignified and adult, never childish. No people, no hands, no text, no letters, no numbers, no logos, no phones, no user interface, no frame, no border. Opaque, edge to edge.
> Subject: a wide cottage garden in golden late afternoon. Exactly in the centre, under an apple tree, a weathered wooden bench seen from the front with a tray holding ONE cream teapot painted with coral roses and TWO matching cups with a little steam: a place set for two people to sit together. The bench and tea fill the middle third of the picture and nothing important lies outside it. Left and right: soft roses, foxgloves, lavender, a white fence and lawn melting into light, calm enough for overlaid text. Strong depth, one focal point.

References: `assets/images/moments/scene_kitchen.jpg`, `scene_home.jpg`, `interest_teapot.jpg`.

## Search prompt

> Use the imagegen skill in its built-in image_gen mode to make exactly ONE landscape 3:2 image, highest quality and largest size available. Style, light and card designs must match the attached images exactly: warm sunlit storybook oil/gouache, dappled leaf light, dark forest green linen (#1E5A39), cream square cards with softly rounded corners. No people, no hands, no text, no letters, no numbers, no logos, no phone, no interface, no border. Opaque, edge to edge.
> Recreate the attached picture of the two teapot cards on green linen with the same roses in the top left and bottom right corners, but seen from a little further away: the pair of identical teapot cards stays exactly centred and spans only 54 percent of the image width and 38 percent of its height, with generous calm green cloth and dappled light all around, and a gentle golden glow around the pair. In the upper right and lower left lie two more cream cards in soft shade, partly out of the picture: one with a coral rose, one with a red-striped deckchair.

References: the two earlier search directions (two cards, six cards).
