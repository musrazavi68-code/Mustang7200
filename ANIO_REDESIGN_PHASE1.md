# ANIO — Redesign phase 1

## Source integration status

The redesigned Flutter source archive is prepared as `ANIO_source_update.zip` (27 files, approximately 58 KB compressed). It contains a Persian RTL home dashboard, ANIO branding, a navy/light-blue visual system, an animated assistant panel, trending-news cards, daily content, unread-news shortcuts, and an expanded RSS source catalogue.

**Repository integration is still pending:** the archive is not yet committed at the repository root. The current repository contains only `mustang720.zip`. Until `ANIO_source_update.zip` is added to the branch, GitHub Actions will deliberately label build artifacts as `legacy-*`, not as a new ANIO release.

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

- Builds Android APK and Flutter Web as separate artifacts.
- Runs on pull requests and pushes to the main branches.
- Prefers `ANIO_source_update.zip` when it is present.
- Falls back to `mustang720.zip` only with an explicit `legacy` artifact name.
- Verifies the expected Flutter project path.
- Runs Flutter tests when a `test/` directory exists.
- Records the selected source archive and its SHA-256 digest in the Actions summary.

## Feature implementation still required

The following requested features are not yet complete and must not be represented as released:

1. **Weather:** province/city selector, hourly and weekly forecasts, clear provider attribution, and separation of official station observations from model forecasts.
2. **Two-player Ludo:** portrait-first responsive board, UNO-inspired visual theme, selectable stone/wood/glass/metal skins, local two-player mode, adaptive AI, turn rules, and full win/restart flows.
3. **Virtual piano:** playable keys, multiple instrument themes, touch feedback, and audio lifecycle testing.
4. **News source management:** add/edit/remove source URLs, source health checks, per-source article counts, and favorite sources.
5. **Culture, art, jobs, and video:** dedicated category screens and source-specific parsing for the requested publishers.
6. **Media reliability:** broken-image fallbacks, URL normalization, Persian text cleanup, and source-level diagnostics.
7. **Release QA:** real Android device testing, browser testing at phone/tablet/desktop breakpoints, offline behavior, accessibility, and signed release configuration.

## Release policy

This pull request remains a draft. Do not merge it as a completed ANIO release until the redesigned source archive is integrated, the requested features are implemented, and the resulting APK/Web artifacts are tested.
