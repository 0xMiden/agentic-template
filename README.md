# Miden Agentic Template

A full-stack Miden development workspace AND an expert Miden companion in one repo. Build Miden dApps end-to-end (Rust smart contracts + React frontend), or use the same setup as a Miden wizard for architecture, debugging, MASM, and design decisions — anything you're working on in the Miden ecosystem.

Start the pinned v0.19 journey with [the agent-first guide](docs/agent-first-v019.md) and run `bash scripts/journey.sh doctor` after setup.

## Two ways to use this repo

**Build Miden dApps.** Scaffold for the full pipeline: write contracts in `project-template/`, validate them with MockChain tests, gate on local-node validation against a real Miden node, then build a React frontend in `frontend-template/` that talks to them. Hooks verify your work on every edit.

**Your Miden wizard.** A senior-level Miden expert wired into your terminal. Architecture decisions, design reviews, debugging existing contracts or frontends, MASM-level questions, planning a new app, picking the right SDK pattern — anything Miden-related, ask here. Backed by the full `0xMiden/agent-tools` skill surface plus the app-developer skills in both submodules, with a hard "verify in source or say so" factuality rule. It's a co-thinker, not an FAQ.

Both modes share the same skills, slash commands, and verification hooks. Pick the mode that fits the task, or move between them in the same session.

## Getting Started

### Prerequisites

- [Rust/rustup](https://rustup.rs/) (host Rust 1.100.1 and contract nightly-2026-09-01)
- [midenup](https://github.com/0xMiden/midenup) for the pinned 0.17.0 contract toolchain
- [Node.js](https://nodejs.org/) 24
- [Yarn Classic](https://classic.yarnpkg.com/) 1.22.22
- Python 3 and Docker with Compose for the local counter stage

### Clone

```bash
git clone --recurse-submodules https://github.com/0xMiden/agentic-template.git
cd agentic-template
```

If you already cloned without `--recurse-submodules`:

```bash
git submodule update --init --recursive
```

### Install Dependencies

```bash
# Checks prerequisites, installs the Miden toolchain, runs locked yarn install, and pre-builds contracts
bash setup.sh
bash scripts/journey.sh doctor
```

`setup.sh` auto-installs Rust, midenup, and Yarn v1 (via npm, when Node and npm are available) if missing. Install Node 24 first. Use Yarn Classic to preserve the frontend lockfile.

## Structure

```
agentic-template/
  project-template/           # Miden smart contracts (Rust SDK)
    contracts/                 # Account components, note scripts, tx scripts
    integration/               # MockChain tests + Testnet counter binary
  examples/local-counter/      # Rust validator for the disposable Docker chain
  frontend-template/           # Miden web frontend (React + TypeScript)
    src/                       # React components, hooks, tests
    public/packages/           # Compiled contract artifacts (.masp files)
```

## Build mode: contracts → validation → frontend

Contracts first, validate against a real local node, then frontend. Frontend work is gated on local-node validation passing.

1. **Build contracts** in `project-template/contracts/` (compile to `.masp` packages).
2. **MockChain tests** in `project-template/integration/tests/` — validate state transitions, note lifecycle, output notes.
3. **Local-node validation** runs the Rust binary in `examples/local-counter/` against a fresh, fee-free Docker chain. Check both commitments, the final count and the node log.
4. **Copy artifacts** — drop `.masp` files into `frontend-template/public/packages/`.
5. **Build the frontend** in `frontend-template/src/`. Mirror the validated Rust binary flow; TDD recommended.

Quick reference:

```bash
# Build a single contract
(cd project-template/contracts/counter-account && miden build --release)

# Run all MockChain integration tests
bash scripts/journey.sh contracts

# From the repository root, validate this counter on a disposable Docker chain
MIDEN_ALLOW_LOCAL=1 bash scripts/journey.sh local
# Adapt the included example and pinned local-node skill for another app.

# Copy the tested pair, run frontend tests and build
bash scripts/journey.sh artifacts
bash scripts/journey.sh frontend

# The counter starts unconfigured. See the guide for Testnet deployment.
(cd frontend-template && yarn dev)
```

See `CLAUDE.md` at the root for full exit criteria and the per-step skill map.

## Wizard mode: ask anything Miden

No build pipeline required. Open Claude Code (or Codex) at the repository root and ask. The same skills the build mode uses are available here, just composed differently:

- **Concepts & basics** — actor model, accounts/notes/transactions, P2ID/P2IDE/SWAP, Felt/Word semantics → `miden-concepts`
- **Writing or reviewing contracts** → `rust-sdk-patterns`, `rust-sdk-pitfalls`, `rust-sdk-testing-patterns`
- **Writing or reviewing a frontend** → `react-sdk-patterns`, `frontend-pitfalls`, `web-client-usage`, `signer-integration`, `vite-wasm-setup`
- **MASM authoring or debugging** → the MASM family in `0xMiden/agent-tools` (`masm-formatting`, `masm-doc-comments`, `masm-padding`, …)
- **Architecture / planning** — compose multiple skills; reference the `examples/miden-bank` app in `0xMiden/tutorials`
- **Going deeper than the skills cover** → `rust-sdk-source-guide` or `frontend-source-guide` to verify against the actual `protocol`, `rust-sdk`, `web-sdk`, `compiler`, and `tutorials` source

Hard rule, encoded in `CLAUDE.md`: any answer must be grounded in skill content or verified in source. "Probably" and "should be" are not acceptable.

See `## Research and Q&A Workflows` in `CLAUDE.md` for the per-mode workflow detail.

## AI Tooling

The AI experience is the core of this template. Skills, hooks, and slash commands are wired in at the repo root, so a single session at this directory gets all of it.

### Skills (three sources)

| Source | Skills | Notes |
|---|---|---|
| `project-template/.claude/skills/` | 9 — `miden-concepts`, `rust-sdk-patterns`, `rust-sdk-pitfalls`, `rust-sdk-testing-patterns`, `rust-sdk-source-guide`, `local-node-validation`, `miden-client-cli`, `account-code-upgrades`, `rust-client-patterns` | App-developer skills, tailored for this template. |
| `frontend-template/.claude/skills/` | 11 after install — committed `miden-concepts` plus 10 SDK skills: `react-sdk-patterns`, `signer-integration`, `web-client-usage`, `vite-wasm-setup`, `frontend-pitfalls`, `testing-patterns`, `frontend-source-guide`, `chain-anchored-execution`, `wallet-adapter-integration`, `observability` | SDK skills install from the pinned npm packages during `yarn install`; refresh with `yarn miden-skills sync`. |
| [`0xMiden/agent-tools`](https://github.com/0xMiden/agent-tools) | 25 upstream (8 shared with the templates + 17 upstream-only: MASM family ×13, guardrails ×4) | Fallback for MASM and protocol-level guidance not covered by the submodules. Frontend and web-client skills come from npm. |

**Precedence:** when the same skill exists in a submodule and in `agent-tools`, prefer the submodule version (it carries app-developer context). Fall back to `agent-tools` for what is not covered downstream.

**Install `agent-tools` once at the user level** so Claude Code auto-discovers both skills and slash commands across all projects:

```bash
git clone https://github.com/0xMiden/agent-tools.git ~/agent-tools

# Ensure user-level Claude Code surfaces exist
mkdir -p ~/.claude/skills ~/.claude/commands

# Skills
ln -sf ~/agent-tools/skills/* ~/.claude/skills/

# Slash commands
ln -sf ~/agent-tools/commands/*.md ~/.claude/commands/
```

### Slash Commands

Five cross-cutting commands from `agent-tools/commands/` are useful at the parent root (require the `agent-tools` install above):

| Command | When to invoke |
|---|---|
| `/review-plan <path>` | Critical review of a design doc or implementation plan. |
| `/review-security <path>` | Web3 / WASM / Rust / TS security audit. |
| `/tech-debt <focus>` | Quantified debt analysis with a prioritized remediation roadmap. |
| `/deps-audit <focus>` | Cargo + npm dependency scan in one report. |
| `/pr-enhance <pr or req>` | PR description + review checklist for a multi-submodule change. |

### Hooks

| Trigger | Action |
|---|---|
| Edit contract file | Auto-build the modified contract (`miden build --release`) |
| Edit frontend file | Type check + run affected tests |
| Task completion | Full verification: contract tests + frontend tests + typecheck + build |

## Updating Submodules

For a deliberate upgrade, review both upstream changes and update the matching pins in the guide, `CLAUDE.md` and `scripts/journey.sh`. Validate the new pair before committing.

```bash
git submodule update --remote --merge
git add project-template frontend-template
git commit -m "Update submodules to latest"
```
