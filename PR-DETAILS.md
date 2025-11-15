# Spotify loyalty analytics contracts

## Overview

This pull request introduces two Clarity smart contracts that turn skipping behavior and rapid vibe changes into on-chain analytics for a Spotify-like experience.

- `skip-rate-predictor` tracks how often a listener skips tracks and computes a simple loyalty score.
- `vibe-shift-audit-log` records an immutable log of dramatic vibe pivots for each listener.

Both contracts are self-contained, use no traits, and avoid cross-contract calls.

## Contracts

### skip-rate-predictor

**Purpose**

Model commitment-phobic listening habits:

- Count, per listener, how many tracks they start.
- Count how many of those plays end in a skip.
- Derive a skip rate and a mirrored loyalty score.

**Key storage**

- `user-stats` map: `principal -> { plays, skips }`.
- `total-plays` and `total-skips` data vars for global aggregates.

**Key entrypoints**

- `record-play(track-id)` – increments total and per-user plays.
- `record-skip(track-id)` – increments plays and skips for the sender.
- `get-user-stats(principal)` – returns raw play/skip counts.
- `get-user-skip-rate(principal)` – returns skip rate as a percentage (0–100).
- `get-user-loyalty-score(principal)` – returns `100 - skip-rate`.
- `is-commitment-phobic(principal)` – flags listeners with a high skip rate.

### vibe-shift-audit-log

**Purpose**

Capture on-chain evidence of abrupt vibe changes:

- Each log entry is immutable once written.
- Off-chain clients can reconstruct a listener's vibe history.

**Key storage**

- `vibe-shifts` map: `id -> { user, block, timestamp, prev-vibe, new-vibe, note }`.
- `user-vibe-stats` map: `user -> { last-id, count }` for quick access.

**Key entrypoints**

- `log-vibe-shift(prev-vibe, new-vibe, timestamp, note)` – appends a new shift for `tx-sender` and returns its id.
- `get-vibe-shift-by-id(id)` – fetches a specific shift.
- `get-user-latest-vibe-shift(user)` – returns the most recent shift for a user, if any.
- `get-user-vibe-shift-count(user)` – counts all recorded shifts for a user.
- `is-serial-vibe-shifter(user)` – labels users who change vibes frequently.

## Testing and checks

- `clarinet check` passes for all contracts.
- The project keeps the initialization files and documentation on `main`, with all contract development on `development`.

## Notes

- No traits or cross-contract calls are used.
- All contract files use the `.clar` extension and target the configured Clarity 3 settings in `Clarinet.toml`.
- The design keeps the logic intentionally simple to make it easy to extend with richer analytics later.