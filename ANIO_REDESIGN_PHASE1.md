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

## Important integration note
The supplied repository currently stores the Flutter project as a ZIP build input (`mustang720.zip`). The prepared replacement archive is a binary artifact and must replace that ZIP as a binary upload; the GitHub text-file API cannot safely rewrite a ZIP archive as UTF-8 text. The prepared archive is available in this ChatGPT conversation as `ANIO_source_update.zip`.

## Not represented as completed
Live weather integration, Instagram Stories, online channel administration, piano playback/haptics, and a full two-player UNO-themed Ludo implementation require separate service/API work and device testing. They are not marked complete by this phase.
