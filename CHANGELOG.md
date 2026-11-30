# Changelog

This file records notable changes to Hear Kitty. Its format follows [Keep a Changelog 1.1.0].

## Unreleased

### Added

- A shared addon manifest for Retail, Forever, Classic Era, Burning Crusade Classic Anniversary, and Mists of Pandaria Classic. Retail and Forever passed live smoke tests. Classic in-game testing is deferred.

### Changed

- Track combo points on the selected target in Forever and Classic. Retail tracks the player's combo points across target changes.
- Mute gameplay cues when WoW restricts the resource count or maximum. Resume from a silent baseline when readings become available again.

### Fixed

- Open the correct settings category with `/hearkitty` and read version information using the addon identifier.
- Preserve per-character options and the selected sound pack when upgrading. Restore the sound pack along with other options when canceling changes in the legacy settings panel.
- Play the final tone when rapid gains extend a queued sequence. Cancel stale gameplay tones after a context change and keep preview settings separate from gameplay playback.

### Removed

- Legacy aura-stack and threshold cues from active tracking in this development build.

## [1.12.3] - 2026-11-23

Upstream release used as the baseline for this changelog.

### Fixed

- Fixed an intermittent tainted-secret error on Forever.

### Removed

- Removed legacy support for vehicle combo points, including the Eye of Eternity drakes.

[Keep a Changelog 1.1.0]: https://keepachangelog.com/en/1.1.0/
[1.12.3]: https://www.wowinterface.com/downloads/info6357-1.12.3.html
