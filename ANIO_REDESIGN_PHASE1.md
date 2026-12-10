# ANIO — Redesign phase 1

## Source integration status

The redesigned Flutter source archive is prepared as `ANIO_source_update.zip` (27 files, approximately 58 KB compressed). It contains a Persian RTL home dashboard, ANIO branding, a navy/light-blue visual system, an animated assistant panel, trending-news cards, daily content, unread-news shortcuts, and an expanded RSS source catalogue.

**Repository integration is present:** the branch contains `ANIO_source_update(2).zip`, which the Android workflow selects when the preferred `ANIO_source_update.zip` filename is absent. The `.anio_overlay` is applied during extraction. The latest Android validation run completed analyzer, tests, formatting, and source-audit upload successfully; APK packaging remains blocked until persistent signing secrets are configured.

## Current prepared source contents

- Reworked Persian RTL home dashboard with ANIO identity and navy/light-blue visual language.
- Animated robot assistant panel with rotating greetings and shortcuts to news and summaries.
- Removed the old CONNECT-focused hero from the home dashboard.
- Trending-news cards using article images, category chips, and article navigation.
- Daily Quran verse and short wisdom card.
- Unread-news preview and shortcuts to news, AI summary, and games.
- Expanded default RSS source catalogue with technology, culture/art, sports, employment, and general-news providers.

## Existing capabilities retained in the source archive

RSS article ingestion, read/star states, offline archive, sorting/layout modes, Telegram public-channel reader, on-device extractive summaries, Sudoku, trivia, and existing game modules.

## Build workflow improvements

- Current active workflow validates Android only; iOS is paused and Web is not part of this Android delivery run.
- Runs on pull requests and pushes to the main branches.
- Prefers `ANIO_source_update.zip`, then the uploaded duplicate filename `ANIO_source_update(2).zip`.
- Falls back to `mustang720.zip` only when neither ANIO archive exists.
- Verifies the expected Flutter project path.
- Requires a Flutter test suite and runs it with one repair retry on failure.
- Applies `.anio_overlay` security, weather, Ludo, and UI fixes before validation.
- Records the selected source archive and its SHA-256 digest in the Actions summary.

## Android implementation status (validated in the current source overlay)

The following core flows are present in the Android source and are covered in part by CI. They are not a claim of complete device QA:

1. **Weather — core implemented:** Iranian province/city selection, current conditions, hourly and seven-day model forecast, explicit Open-Meteo attribution, disclaimer that these are not official IRIMO station observations, malformed-response validation, stale-request protection, and retry UI. Remaining: broader provider comparison and live-device verification.
2. **Two-player Ludo — core implemented:** portrait-first board, local human-vs-human and adaptive robot modes, four selectable board skins (stone/wood/glass/metal), legal moves, safe squares, captures, exact finish, six/extra-turn rules, win and restart flows. Remaining: extended gameplay simulation and device-size/accessibility QA.
3. **Virtual piano — core implemented:** playable two-octave keys, selectable instrument palettes, haptic feedback, generated local audio, and protection against overlapping playback/disposal races. Remaining: real-device audio latency and lifecycle testing.
4. **News source management — core implemented:** add/edit/remove RSS/Atom sources, URL validation, duplicate prevention, and per-source success/error health indicators. Remaining: favorite/pinning workflow and bulk source-management controls.
5. **Culture, art, jobs, and video:** dedicated discovery portals and source links are present. Remaining: deeper source-specific ingestion/parsing and verification of publisher availability.
6. **Media reliability:** URL validation, image fallbacks, Persian/Arabic text normalization, and source diagnostics are present in the source overlay. Remaining: broader fixture coverage across real publisher feeds and offline scenarios.
7. **Internal test QA:** CI analyzer, tests, formatting, and source audit are checked on every run. A debug-signed test APK is now the default for private device review. Still required: verify the actual APK artifact from the latest run, physical Android device testing, offline/accessibility checks, and regression feedback from the user. Persistent release signing and public release checks are deliberately deferred.

CI test coverage is a regression gate, not proof of every gameplay path or external publisher integration.
## Release policy

This pull request remains a draft. Do not treat this draft as a public release. Keep Android internal-test APKs separate from any future signed release. iOS and Web delivery remain outside this Android testing pass.
