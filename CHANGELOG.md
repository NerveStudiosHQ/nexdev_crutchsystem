# Changelog

All notable changes to **nexdev_crutchsystem** are documented here. The top entry is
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

## v1.0.5

### Added
- Discord logging: EMS give/remove, hospital NPC removals, `ForceCrutch` /
  `RemoveCrutch` export calls, admin actions, and broken crutch items can each
  post to their own webhook (with a `default` fallback), including player
  identifiers, per-event embed colors, and a configurable bot name/avatar.
- New `sv_config.lua` — a server-only config file for webhook URLs and
  future secrets. It is never streamed to clients and is escrow-ignored so
  it stays editable.

## v1.0.4

### Added
- `Config.BlockCombat` — fully disables fighting while crutched: punching /
  melee, aiming and shooting are blocked and any drawn weapon is instantly
  holstered. The crutch no longer drops when the player tries to punch — it
  stays attached until removed by EMS/admin or paid off at the hospital NPC.
- `Config.BlockSprint` — blocks sprinting while crutched.

### Notes
- Both options default to `false`, which keeps the previous behavior
  (punching detaches the crutch, drawing a weapon hides it).

## v1.0.3

### Added
- Full `wasabi_crutch` interop at the hospital NPC: players wearing **only** a
  wasabi crutch now see the "Remove Crutch" option, pass the server-side
  money/location gates, and get their crutch removed (uses wasabi's
  `IsCrutchActive` + `RemoveCrutch` exports).
- `isActiveExport` field on `Config.CrutchResources` entries — any third-party
  crutch resource with an is-active client export can plug into the same flow.
- EMS "Remove Crutch" (NUI menu and ox_lib fallback) now also fires the
  third-party removal hooks (`wasabi_crutch`, `ak47_crutch`, `ak47_qb_crutch`)
  on the target.

### Fixed
- The hospital medic NPC could not remove a wasabi crutch: the interaction and
  all server gates were tied to nex's own crutch state, so the compatibility
  hooks in `Config.CrutchResources` were unreachable for wasabi-only patients.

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
