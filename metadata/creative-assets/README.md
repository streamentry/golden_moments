# App Store banners

Product page header and search results image for iOS 27 and later, made on 2026-12-31
with the image generation skill of Codex (built-in mode) from this app's own scene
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

> Use the image generation skill in its built-in mode to make exactly ONE landscape image, the widest aspect ratio you can (target 21:9), highest quality. Match the painting style of the attached reference images: warm, sunlit, finely detailed storybook oil/gouache painting with dappled leaf light, coral roses, cream china and deep natural greens. Dignified and adult, never childish. No people, no hands, no text, no letters, no numbers, no logos, no phones, no user interface, no frame, no border. Opaque, edge to edge.
> Subject: a wide cottage garden in golden late afternoon. Exactly in the centre, under an apple tree, a weathered wooden bench seen from the front with a tray holding ONE cream teapot painted with coral roses and TWO matching cups with a little steam: a place set for two people to sit together. The bench and tea fill the middle third of the picture and nothing important lies outside it. Left and right: soft roses, foxgloves, lavender, a white fence and lawn melting into light, calm enough for overlaid text. Strong depth, one focal point.

References: `assets/images/moments/scene_kitchen.jpg`, `scene_home.jpg`, `interest_teapot.jpg`.

## Search prompt

> Use the image generation skill in its built-in mode to make exactly ONE landscape 3:2 image, highest quality and largest size available. Style, light and card designs must match the attached images exactly: warm sunlit storybook oil/gouache, dappled leaf light, dark forest green linen (#1E5A39), cream square cards with softly rounded corners. No people, no hands, no text, no letters, no numbers, no logos, no phone, no interface, no border. Opaque, edge to edge.
> Composition, seen from straight above: in the exact centre two IDENTICAL cream cards side by side, each with the same rose-painted cream teapot, together spanning 52 percent of the image width and each about 38 percent of the image height, with a gentle warm golden glow around the pair. Clearly separated from them and in softer shade, four other cards of the same size lie face up around the edges and are partly cut off by the image border: a coral rose card at far left, a red-striped deckchair card at far right, a loaf of bread card at the top, a garden bench card at the bottom. One loose real rose with leaves in a lower corner. The glowing pair must be unmistakably the subject at thumbnail size.

References: the two earlier search directions (two cards, six cards).

# Google Play banner (feature graphic)

`play-feature-graphic-1024x500.png` replaced the purple banner with old app screens and a timer on
2026-12-31. It is set for `en-US`, the only language that had its own banner. It has no words and is
an illustration, not a picture of the app's screens. `play-feature-graphic-source.png` is the image as
generated (1774 x 887), scaled down for the export.

Three directions were compared: two upright cards in a garden, cards seen from above, and a real
teapot between two cards. The first was refined in two versions, using the garden and light of the
third; the version without cups was chosen because it reads best at thumbnail size.

## Google Play prompt

> Use the imagegen skill in its built-in image_gen mode to make exactly ONE wide landscape image, aspect ratio 2:1 (target 2048x1000 or larger), highest quality. Two images are attached. From the FIRST take the composition: two IDENTICAL cream square cards with softly rounded corners, each with the same rose-painted cream teapot, standing upright side by side, exactly centred, facing the viewer. From the SECOND take the garden, the golden evening light, the colours and the teapot design. Warm sunlit storybook oil/gouache, finely detailed, dignified and adult. The two cards must be the brightest thing in the picture, warm cream lit by golden sun with a gentle golden rim of light, sharp and level, equal in size and height, about 58 percent of the image height, together about 56 percent of the image width, with a narrow gap between them. They stand on a table with forest green linen (#1E5A39) and dappled leaf light. No other cards. No people, no hands, no text, no letters, no numbers, no logos, no phones, no user interface, no frame, no border. Opaque, edge to edge. It must read clearly at 300 pixels wide. Nothing important in the outer 12 percent on any side.
> The table is otherwise calm and empty except for one loose coral rose with leaves lying low in front of the gap between the cards. Behind them a deep green garden, darker and softly blurred so the cards stand out strongly, with a few coral roses and lavender framing left and right and a glow of low sun directly behind the cards.

References: the first and third directions.
