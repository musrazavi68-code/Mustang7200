# ANIO — Design and platform requirements (addition, 2026-12-10)

This document supplements the existing ANIO requirements. It does not replace existing features or authorize merging the draft PR.

## Platforms and responsive layouts
- Keep Flutter as the application implementation framework.
- Add native iOS delivery to the target matrix alongside Android and Web; include iPadOS support.
- Plan and validate responsive layouts across phone, large-phone, landscape, tablet, desktop/web, and foldable form factors, including compact/expanded foldable states and iPad split/multitasking widths.
- Do not claim an iOS build is available until Apple signing, provisioning, and a successful iOS build on a macOS runner are configured and verified. Android/Web success does not prove iOS success.
- Use adaptive navigation, safe areas, orientation-aware constraints, and breakpoint-based layouts rather than fixed pixel positioning.

## Figma design workflow
- Use Figma in addition to Flutter: establish page flows, low/high-fidelity screens, reusable components, design tokens, variants, and responsive frames before translating the approved design into Flutter.
- Maintain design-to-code parity for typography, spacing, colors, radii, shadows, card treatments, and interaction states.
- Keep the Figma source/design handoff distinct from the Flutter source. Do not claim a Figma file or prototype has been created until an actual Figma workspace/file is connected and the artifact exists.

## Uploaded hand sketch — visual direction
Treat the newly supplied hand sketch (2026-12-10) as the primary visual reference for the next UI design pass. Preserve its four-screen composition and visual intent:
1. Welcome/entry screen: deep navy background; prominent media/play panel near the top; friendly interactive robot/assistant in the middle; concise helper copy and two small round shortcut controls near the bottom.
2. Daily dashboard: a compact weather and daily-information panel with city/condition, multi-day forecast icons, quick status/action icons, and a clean vertical arrangement of information cards.
3. Visual discovery/cards screen: top utility row with search, refresh, and filter controls; a dense, evenly spaced grid of large rounded image cards.
4. News screen: top utility row and category/filter chips; image-led, asymmetrical/masonry-style news cards with varied card sizes and clear text overlays.
- Use the sketch's dark navy surfaces, luminous blue accents, rounded translucent/glass-like cards, soft depth, and expressive image color as inspiration; refine for legibility, accessibility, and production-quality consistency.
- Keep Persian RTL as the default content direction while supporting localized text expansion and platform-native behavior.

## Design validation
- Produce Figma frames for representative narrow phone, large phone, foldable compact/expanded, iPad portrait/landscape, and web/desktop widths.
- Validate text scaling, safe areas, touch targets, keyboard/scroll behavior, image aspect ratios, loading/empty/error states, and navigation on each layout class.
- Preserve all previously requested ANIO capabilities and existing working source features while applying the new visual system.

## News category frames (addition, 2026-12-10)
- Draw a thin 1.25 px category-specific outline around every article card; keep it consistent in the main news list and assistant search results.
- Sports: phosphor/lime green; technology: turquoise; culture and arts: purple; politics: black with a subtle contrast halo; social: yellow; employment: white.
- Additional categories: economy amber, health coral, science indigo, entertainment pink, environment leaf green, international slate blue, and general news luminous blue.
- Resolve category from the source/feed category first. If it is missing or generic, score title and body keywords; ties or low-confidence classifications fall back to general news rather than forcing a wrong category.
- Use the same resolver anywhere a category frame is rendered, including list cards and assistant search previews; preserve RTL, contrast, clipping, tap targets, and screen-reader labels.
- Add unit tests for category precedence, Persian/Arabic character normalization, keyword fallback, and unknown-category behavior.


## Figma design handoff (2026-12-10)
- Editable Figma file: https://www.figma.com/design/Tu2xGa286wm6Cv4ssQ8XuT
- Created frames: welcome, daily dashboard, discovery/cards, news, foldable compact (360 px), foldable expanded (720 px), tablet landscape (1024 px), and desktop (1440 px).
- Phone frames use 390 × 844 px. Responsive samples use 360 × 800, 720 × 900, 1024 × 768, and 1440 × 900 px.
- Text layers use Noto Sans Arabic for Persian RTL content. Frame and text-layer inventory was read back from Figma; all eight frames and their editable text nodes were verified.
- Repeated category-chip and news-card local components were created in the file.
- Current media areas are editable color placeholders, not final licensed photography. The Figma file is a design prototype, not proof that Flutter screens have been fully ported or that Web/iOS builds exist.
