# Changelog

All notable changes to **nex_crutchsystem** are documented here. The top entry is
what gets published to the GitHub release and the Discord announcement, so keep it
curated. Format follows [Keep a Changelog](https://keepachangelog.com/) and this
project adheres to [Semantic Versioning](https://semver.org/).

> How releases work: bump `version` in `fxmanifest.lua`, add a matching
> `## vX.Y.Z` section at the top of this file, then push to `main`. The release
> workflow tags the version, pulls these notes via `detect-version-bump.mjs`
> (`curatedNotes()`), and posts them to Discord. With no matching section it falls
> back to auto-generated notes parsed from commit messages.
>
> Group entries under `### Added` / `### Changed` / `### Fixed` / `### Notes`
> subheadings — the Discord announcement (`build-discord-payload.mjs`) renders
> those sections. Bullets written without a subheading are shown under Notes.

## v1.0.2

### Added
- `Config.Locale` to select the active language (maps to `locales/<code>.json`).

### Changed
- Locales migrated to the ox_lib JSON system. Translations now live in
  `locales/en.json`; drop a `locales/<code>.json` file to add a language.

### Fixed
- `Config.CrutchItem = false` now correctly disables the inventory item path.
  EMS prescribe / force-apply still works without an item.

## v1.0.1-hotfix1

Baseline changelog entry for the current shipped release.
Crutch system — usable item, EMS prescribe/remove, hospital NPC remover,
framework-agnostic, React/Tailwind NUI.

_Curated, per-version notes are tracked here from this release onward — add a new
`## vX.Y.Z` section above this one on each version bump._
