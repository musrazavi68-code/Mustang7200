# ANIO — Redesign phase 1

## Source integration status

The redesigned Flutter source archive is prepared as `ANIO_source_update.zip` (27 files, approximately 58 KB compressed). It contains a Persian RTL home dashboard, ANIO branding, a navy/light-blue visual system, an animated assistant panel, trending-news cards, daily content, unread-news shortcuts, and an expanded RSS source catalogue.

**Repository integration is present:** the branch contains `ANIO_source_update(2).zip`, which the Android workflow selects when the preferred `ANIO_source_update.zip` filename is absent. The `.anio_overlay` is applied during extraction. The Android workflow now defaults to a DEBUG-signed internal test APK. Persistent release signing is optional and only required when `build_mode=release` is explicitly selected. The APK artifact is for private device testing only.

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
- Defaults to `build_mode=debug` for installable private testing; release signing is deferred until explicitly requested.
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
7. **Internal test QA:** CI analyzer, tests, formatting, source audit, APK alignment, package identity, SDK metadata, and APK signature checks are run in the Android workflow. A debug-signed test APK is the default for private device review. CI cannot replace physical-device validation: installation/update behavior, offline operation, accessibility, audio latency, gameplay sessions, and responsive layouts still require a real-device pass. Persistent release signing and public release checks are deliberately deferred.

CI test coverage is a regression gate, not proof of every gameplay path or external publisher integration.
## Release policy

This pull request remains a draft. Do not treat this draft as a public release. Keep Android internal-test APKs separate from any future signed release. iOS and Web delivery remain outside this Android testing pass.


## Remaining five validation tracks (internal test phase)

Implementation and automated regression coverage have been extended on branch `anio-redesign-phase-1`:

1. **RSS source management — implementation added:** persistent pin/favorite state, pinned-first ordering, multi-select, bulk category editing/removal, and multi-line bulk import. The import parser rejects non-HTTPS URLs, credential-bearing URLs, malformed rows, and duplicates against both existing sources and the current batch. Automated parser tests are included. Full UI/device verification remains.
2. **Culture, art, jobs, and video discovery — mapping tests added:** article and feed filtering now share one source-mapping function, with regression tests for culture/art, employment, technology/video, and unknown categories. Portal empty/error states and publisher-site fallback remain. Third-party feed availability is external and must be monitored.
3. **Media and offline reliability — safety tests added:** the shared article-image fallback now uses a tested HTTPS publisher-favicon resolver; relative media URLs are resolved against the article URL and unsafe/malformed URLs are rejected. Existing cached-image placeholder behavior remains. Slow-network, offline cache restoration, and live publisher fixtures still need device/network verification.
4. **Interactive feature QA — rule tests expanded:** Ludo legal moves, six-to-exit, exact finish, track mapping, safe-square capture, and invalid dice are now extracted into testable rules. Existing weather payload and stale-response guards remain covered by tests. Full match sessions, piano playback latency/disposal, and weather refresh/error behavior still need handset verification.
5. **Responsive/accessibility QA — partial:** breakpoint classification tests cover compact phones, large phones, tablet/split widths, and desktop/foldable-expanded widths. Full visual layout, font scaling, RTL screen-reader semantics, contrast, focus traversal, and touch-target inspection still require device and accessibility testing.

Do not mark the five tracks fully complete solely from analyzer/test success. The latest CI run must pass, and physical-device/network/accessibility checks remain outstanding where stated.

## Workflow failure review and evaluator hardening (runs 225–242)

The historical Actions review identified two repeated source-level failure patterns:
- Runs 225–227: `parseFeedImportText` was called by the feed manager without the corresponding helper being visible in that page's imports. The current page imports `feed_manager_logic.dart`, and the parser has dedicated validation tests.
- Runs 231–238: the Ludo exact-finish regression test contained incorrect expected indexes. The assertions were corrected against the extracted legal-move rule; no gameplay behavior was weakened to make tests pass.

Runs 239–242 completed successfully after those fixes. Run 242 passed 41 Flutter tests, static analysis, format verification, source consistency audit, APK build, and installability verification.

The workflow evaluator now has a deterministic failure-triage helper:
- classifies missing Dart declarations/imports, test expected/actual mismatches, and transient dependency/network errors;
- self-tests its own diagnostic patterns on every safe-repair run;
- runs safe Dart fixes and formatting, then compares source fingerprints;
- retries Flutter tests only when safe repairs actually changed Dart sources;
- does not rewrite semantic test expectations automatically and reports unresolved failures rather than masking them.

The workflow concurrency group is unique per run and `cancel-in-progress: false`; active and queued builds are not cancelled by later commits. This evaluator is a safe deterministic repair/diagnosis layer, not an autonomous semantic code author: logic changes still require explicit review and regression tests.


## ANIO progress ledger (2026-12-11)

Percentages below are engineering estimates based on committed source, automated tests, and the latest successful Android CI run. They are not a claim of completed physical-device QA.

| Feature / idea | Progress | Implemented and verified | Remaining for 100% |
|---|---:|---|---|
| ANIO Persian RTL dashboard and visual identity | 90% | Dashboard, branding, navy/light-blue visual system, assistant panel, trending and daily-content cards are in source | Visual review on compact/large/foldable devices; font scaling and screen-reader pass |
| RSS ingestion and source management | 88% | Add/edit/remove, URL checks, duplicate prevention, favorites/pinning, bulk selection/edit/remove/import, parser tests | Full interaction walkthrough, persistence/restart and malformed real-feed tests on device |
| Culture, art, jobs and video discovery | 78% | Portals/source links and shared source mapping with category regression tests | Portal empty/error states, publisher fallback walkthrough and live provider availability |
| News media and offline reliability | 72% | Safe URL resolution, image fallback, Persian/Arabic normalization and related unit tests | Slow-network, offline cache restoration/retry and real publisher fixture matrix |
| Ludo two-player and adaptive AI | 85% | Core board modes/skins and extracted movement rules; legal move, capture, safe-square, exact-finish and restart-related regression coverage | Full match simulations, adaptive-AI quality review, touch/layout/accessibility testing on devices |
| Virtual piano | 70% | Two-octave playable UI, instrument palettes, local generated audio and lifecycle safeguards | Real-device latency, overlapping-note quality and background/foreground lifecycle tests |
| Weather | 80% | Location selection, forecast models, attribution/disclaimer, payload validation, stale-response guard and retry UI | Live provider/network scenarios, refresh/error/stale UI verification on devices |
| Responsive layout and accessibility | 55% | Breakpoint classification tests for compact, large, tablet and expanded widths | Actual visual checks, foldable transitions, text scaling, RTL semantics, contrast, focus order and touch targets |
| Failure evaluator / safe repair | 95% | Known failure classifiers and self-tests; source fingerprint prevents futile unchanged retries; latest run 247 passed | Expand fixtures for unseen compiler/plugin failures; semantic fixes still require reviewed code changes |
| Android build and APK integrity | 92% | Android build, package/label/version/SDK checks, zip alignment, signature verification and artifact upload passed in run 247 | Install/update and runtime smoke test on physical Android devices |
| iOS / iPadOS / Web delivery | 0% in this Android phase | Explicitly outside current Android workflow; iOS job is paused | Separate platform implementation, responsive QA, signing and distribution workflows |

### Current completion estimate

- Android source implementation and CI regression gate: **about 84%**.
- Private Android test-package readiness: **about 92%** (APK built and CI-verified; physical-device install/runtime is not yet confirmed).
- Whole multi-platform product vision (Android + iOS/iPadOS + Web): **about 65%** because iOS/iPadOS and Web are not delivered in this phase.
- Five QA tracks are **not 100% closed**; each still has the manual or integration checks listed above.

### Latest CI evidence

Run 247 on branch `anio-redesign-phase-1` completed successfully. Flutter tests: 41 passed; `flutter analyze`: no issues; format, Android APK build, APK alignment/signature/installability checks and artifact uploads passed. The uploaded APK artifact is named `Anio.apk`. It is a debug-signed private test build, not a public release. CI success does not establish physical-device, external-feed, offline, audio-latency or accessibility acceptance.

### Definition of 100% completion

A feature reaches 100% only after its automated tests pass, its manual/device checklist is recorded as passed on the target device classes, external dependencies are verified where relevant, and no known high-priority defects remain. iOS/iPadOS and Web require their own build and QA evidence before the whole product can be called complete.
