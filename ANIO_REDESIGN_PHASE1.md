# ANIO — Redesign phase 1

This branch records the first source-side redesign pass prepared from the supplied Flutter source archive.

## Included in the prepared source archive
- Reworked Persian RTL home dashboard with ANIO identity and navy/light-blue visual language.
- Animated robot assistant panel with rotating greetings and shortcuts to news and summaries.
- Removed the old CONNECT-focused hero from the home dashboard.
- Added visual trending-news cards using article images, category chips, and article navigation.
- Added daily Quran verse and short wisdom card.
- Added unread-news preview and shortcuts to news, AI summary, and games.
- Expanded default RSS source catalogue with technology, culture/art, sports, employment, and general-news providers.

## Existing capabilities retained
RSS article ingestion, read/star states, offline archive, sorting/layout modes, Telegram public-channel reader, on-device extractive summaries, Sudoku, trivia, and existing game modules.

## Build workflow update
The proposed GitHub Actions workflow now includes Android APK and Flutter Web release builds, and uploads them as separate artifacts. It also adds pull-request validation as a trigger. This workflow change is in this draft PR; it has not yet been executed or validated by GitHub Actions.

## Important integration note
The repository still uses `mustang720.zip` as its build input. The prepared replacement archive `ANIO_source_update.zip` is available in the ChatGPT conversation, but it has not been uploaded as the repository's binary build input. The workflow therefore still builds the ZIP currently stored in the repository, not the prepared redesign archive.

## Not represented as completed
Live weather integration, Instagram Stories, online channel administration, piano playback/haptics, and a full two-player UNO-themed Ludo implementation require separate service/API work and device testing. They are not marked complete by this phase.

## Validation status
No new APK or Web artifact has been produced from this PR yet. Do not treat this branch as a tested release or merge it as the completed ANIO app.
