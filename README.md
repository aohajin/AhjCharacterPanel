# AhjCharacterPanel

*A usable CharacterPanel without the massive bloat of useless crap — now back in active maintenance.*

AhjCharacterPanel is a community-maintained continuation of the popular addon **BetterCharacterPanel** (BCP). Every feature from the original addon is preserved, bugs are being fixed, and updates are released here.

## Features

- **Item level** — shown directly on every equipped slot, color-coded by quality.
- **Enchants** — displayed next to the item, shortened to a readable name with a quality icon, and a red "No Enchant" warning at max level whenever a slot should have one.
- **Gems** — socket icons shown next to the slot, including clearly-marked empty sockets you're expected to fill.
- **Durability** — a slim status bar on each slot that shifts from green to red as your gear wears down.
- **Wrong-gear detection** — slots with an armor type or primary stat that doesn't match your class and spec are flagged with a red X and a desaturated icon.
- **Inspect support** — everything above also works when inspecting other players, plus their overall item level is shown with color thresholds.

No configuration required — it just works for you and for anyone you inspect.

## Development

- `AhjCharacterPanel.lua` — addon source.
- `Locales.lua` — localization (enUS base, zhCN/zhTW overrides).
- `AhjCharacterPanel.toc` — addon table of contents (`## Interface: 120100` for 12.1.0).
- `description.txt` — CurseForge page description (Markdown).

### Releasing

Tag a release (`v*`) and push; the GitHub Action (`.github/workflows/main.yml`) packages the addon with [BigWigs packager](https://github.com/BigWigsMods/packager) and uploads it to CurseForge and GitHub Releases. Requires the `CF_API_KEY` repository secret.

## License

This is a community-maintained continuation of BetterCharacterPanel by Grim. See the CurseForge project page for details.
