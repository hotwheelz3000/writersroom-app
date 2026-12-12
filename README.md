# Writers Room

An iPhone app for outlining a TV show: the show's logline and engine, your characters, and each episode as a board of index-card scenes across four acts.

## Features

- **Show:** title, logline, episode engine and notes, with tips for each.
- **Characters:** name, role, want, flaw and relationships, plus a colour that shows on every scene they're in. Missing wants and flaws are flagged.
- **Episodes:** a progress ring and a next step for each episode. Each episode is a board of four acts.
- **Scene cards:** tap to edit. Long-press and drag a card onto another card or an act to move it, or use the card's menu (move up/down, move to act, duplicate, delete).
- **Search:** every word you type has to match, across scenes, characters, episodes and notes.
- **Export:** share the full outline as text, or one episode as a Fountain script file (opens in Final Draft, Highland, WriterSolo and most script apps).
- **Import:** bring over your work from the Outline builder web page: tap Copy backup there, then Show → Import from the web page.

Everything is saved on your phone.

## Rust core

Search, export, progress checks and backup import live in `rust/src/lib.rs` (called from Swift through UniFFI), so an Android version can share them.

## Download

```
https://github.com/hotwheelz3000/writersroom-app/releases/download/latest/WritersRoom-1.0.ipa
```

The IPA is unsigned. Sign it when installing, for example with Signulous.
