# Spotify-Playlist-Commitment-Phobia-Analyzer

Tracks how often you skip songs you swore you loved, then judges your musical loyalty.

## Overview

This Clarinet/Clarity project contains two on-chain contracts that model listener behavior around track skipping and rapid "vibe shifts" in a Spotify-like context.

- `skip-rate-predictor`: Records how often a listener skips tracks and computes skip rates and simple loyalty scores.
- `vibe-shift-audit-log`: Maintains an immutable log of each time a listener abruptly changes their musical vibe.

Each contract is self-contained, with no cross-contract calls or trait usage.

## Contracts

### skip-rate-predictor

**Goal:** Forecast when a listener is likely to bail on a track before the chorus, and quantify how "commitment-phobic" they are.

Core ideas:
- Track, per user, the number of tracks started vs. the number of tracks skipped.
- Allow users to record play and skip events.
- Compute a skip rate and a loyalty score derived from those statistics.
- Expose read-only views so external indexers or frontends can build richer analytics.

### vibe-shift-audit-log

**Goal:** Keep an immutable on-chain log of every embarrassing vibe pivot (e.g., going from doom metal to bubblegum pop in one session).

Core ideas:
- Append-only log of "vibe shift" events per user.
- Each event includes a timestamp, previous vibe, new vibe, and an optional short note.
- Read-only views to retrieve the latest vibe shift or list all shifts for a user.

## Data & Assumptions

- Users are identified by their principal.
- Time is modeled using block height and/or user-supplied timestamps.
- The contracts do not attempt to verify that a track actually played in Spotify; they assume an off-chain indexer or client sends accurate events.

## Development Workflow

### Requirements

- Clarinet CLI
- Node.js (for the generated `package.json` tooling)
- Git & GitHub CLI (`gh`)

### Setup

```bash
clarinet check
```

This command validates all Clarity contracts in the `contracts/` directory.

### Branching Model

- `main`: Holds the Clarinet project initialization and documentation (including this `README.md`).
- `development`: Active development branch containing the Clarity contracts and any additional configuration.

## Testing

Clarinet will scaffold a `tests/` directory that can be extended with unit tests in JavaScript/TypeScript. After adding tests, you can run:

```bash
npm test
```

or use any Clarinet-specific test commands defined in `package.json`.

## Repository Structure

- `Clarinet.toml` – Clarinet project configuration.
- `contracts/` – Clarity smart contracts (`.clar`).
- `settings/` – Network configuration for Devnet/Testnet/Mainnet.
- `tests/` – Contract tests.
- `.vscode/` – Editor tasks and settings.
- `package.json` – Node.js tooling configuration.

## Future Extensions

- Deeper loyalty analytics (e.g., genre stickiness, session-based metrics).
- Leaderboards of most loyal / most skip-happy listeners.
- Integration with off-chain services to visualize skip trends over time.
