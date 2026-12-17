# Build a first Miden app with an agent — v0.19

Start with the counter in this workspace, prove its state transition, then reuse
that flow for your app. The automated checks and remaining runtime gates are
listed below.

## 1. Acquire matching context

Clone recursively and preserve the checked-in submodule pins and lockfiles
until you deliberately migrate.

```bash
git clone --recurse-submodules https://github.com/0xMiden/agentic-template.git
cd agentic-template
```

This guide targets the dependency pins below. If your checkout differs, inspect
the release context before applying these commands.

| Resource | Read it for |
| --- | --- |
| Root `AGENTS.md` and `CLAUDE.md` | Agent entry, pinned context, gates and evidence |
| `project-template/README.md`, `CLAUDE.md`, `.claude/skills/` | Rust contracts, client, MockChain and local-node patterns |
| `frontend-template/AGENTS.md` | Browser app flow and installed SDK guidance |
| Installed `@miden-sdk/*/AGENTS.md` and synced skills | APIs matching the installed browser packages |
| [Agent tools](https://github.com/0xMiden/agent-tools/tree/b746c50e25bb027bc78ab7510e2a9bc2c15b44a9) | Shared protocol/MASM/review guidance; follow its install instructions |
| [Migration guide](https://github.com/0xMiden/docs/blob/b588fdabe9b13ef2eedb18cbd892f44dfaeaf25c/docs/builder/migration/index.md) | Upgrading a v0.18 app to v0.19 |
| [Release dashboard](https://brianseong99.github.io/miden-release-dashboard/?release=0.19) | Dependency/release status and documentation publication |

Frontend install already syncs ten SDK skills via `@miden-sdk/create@0.19.1`.
Do not duplicate those skills manually. Its `prepare` tolerates errors; check
`.claude/skills/` and run `yarn miden-skills sync` if synchronization failed.
Setup runs that sync explicitly so its failure cannot be hidden by `prepare`.
Claude-specific slash commands/hooks are not guaranteed to execute in other
agents: run the journey commands explicitly and read their output.

| Layer | Reviewed baseline |
| --- | --- |
| Project submodule | `190fbd12cfc0ef199362e23924274d1146909f1a` |
| Frontend submodule | `ea5778e7b3593096d3e4c9e10571211d025287bd` |
| Contract channel / compiler / guest SDK | `0.17.0` / `0.11.0` / `0.15.0` |
| Protocol / Rust client and store / VM | `0.19.0` / `0.19.1` / `0.36.7` |
| Browser core, React, adapters and tooling | `0.19.1` |
| Host Rust / local node | `1.100.1` / `0.18.4` |
| Rust contract toolchain | `nightly-2026-09-01`, from the checked-in file |

Use the checked-in resolution. The contract channel supplies the guest
compiler and libraries. The Rust client and browser SDK follow their own
release schedules.

## 2. Diagnose, install, build and test

Install Node 24. The locked Vitest suite fails on Node 26 when it reads `localStorage`.
Setup can install Rust via rustup, midenup via
`cargo install midenup` and Yarn Classic 1.22.22 via npm if missing.
Check for stale `MIDENUP_TOOLCHAIN` or `CARGO_MIDEN` overrides first.

```bash
bash setup.sh
bash scripts/journey.sh doctor
bash scripts/journey.sh contracts
```

Setup runs `midenup install` in `project-template` to select just the components
in `miden-toolchain.toml`. It preserves the frontend lockfile and builds each
contract from its own directory so rustup selects the contract nightly.
`doctor` checks prerequisites and source pins without installing anything.
The `contracts` and `testnet` stages set `MIDENUP_HOME` via `midenup show home`
for managed builds. The locked integration test rebuilds both packages and
asserts the MockChain counter transition on the v0.19 host.

### Example prompt

> Read AGENTS.md and the installed version-matched guidance. Explain the counter
> account, increment note and two transactions from source. Run doctor, then
> the authorized build and test stages. Report results and blocked steps
> before changing behavior.

## 3. Validate on a real local node and extend the app

The included app-specific localhost validator exercises this counter on a fresh,
fee-free chain using real node services, separate from MockChain:

```bash
# Requires Python 3, Docker Compose, host Rust 1.100.1 and packages built by the contracts stage.
MIDEN_ALLOW_LOCAL=1 bash scripts/journey.sh local
# Use fresh ports. After both commits, the wrong count must fail with exit 1.
python3 scripts/local_node.py --rpc-port 59291 --health-port 59292 --expected-count 2
```

Node, validator, ntx-builder, prover and genesis utility images are version
0.18.4 and digest-pinned. The Rust SDK v0.19.1 lockfile selects this node.
The host validator uses Rust client and SQLite store 0.19.1.
The services run in one disposable Docker container. Only RPC port 58291 and
health port 58292 bind to loopback. Override them with `--rpc-port` and
`--health-port` on `python3 scripts/local_node.py`.
No existing store is reused or reset. Each run generates a new chain and client
under `local-node-runs/<id>/`, and stops only its uniquely named Compose project.
Containers and state remain available for review. Follow your cleanup policy. The [validator fixtures](../local-node/fixtures/README.md) are public test material.

The Rust validator rejects non-loopback URLs, existing state and fee-charging
chains. It syncs, creates fresh sender/counter accounts, publishes the increment
note, waits for publication and consumption commitment, then asserts the final
counter value. A failed assertion or connection returns nonzero. The runner
writes `report.json`, `validator.log` and `node.log`; the JSON distinguishes
`kind: real-local-node`, readiness, validator exit code, node errors and shutdown.
A passing run does not establish browser or wallet behavior.

For a different app, define state invariants and expected failures, implement
contracts, add MockChain assertions, then adapt this real-node flow. Use the root
`local` stage for this counter. The project submodule's `increment_count`
binary targets Testnet.
Read the [released node helper](https://github.com/0xMiden/rust-sdk/blob/v0.19.1/scripts/start-test-node.sh)
and the pinned local-node skill when extending the topology. Fee funding,
account admission and private-note transport require separate validation;
this fee-free public counter does not exercise those features.

Copy both format-7 packages together after the local counter passes. The
frontend tests and production build run without a Testnet deployment.

```bash
bash scripts/journey.sh artifacts
bash scripts/journey.sh frontend
```

Mirror the proven Rust transaction flow in your UI. Serialize direct WASM
access via `runExclusive`. Avoid nesting SDK hooks that already acquire that
lock. Validate real signers separately if your app adds wallet integration. Review authentication and account upgrades from the
pinned skills; MockChain coverage alone does not establish network upgrade
consumption.

## 4. Optional Testnet counter → browser handoff

Use a fresh checkout and browser profile for this demo. Preserve existing
keys and stores. Never reset them to recover from an error.
Confirm that the Testnet RPC, faucet and remote prover support v0.19.
The binary writes `keystore/` and `store.sqlite3` under
`project-template/integration/.miden-demo-v0.19/`.

```bash
MIDEN_ALLOW_TESTNET=1 bash scripts/journey.sh testnet
```

This explicitly opts into testnet submissions. The binary prints counter and
sender IDs. Request public funding notes for both from the
[testnet faucet](https://faucet.testnet.miden.io/) while it waits. The helper checks
the P2ID script and native fee asset before consuming funding notes. It
then publishes and consumes the increment note, waits for both commitments and asserts
`Verified committed counter value: 1`. It can report account registration is
required. Follow that chain’s admission process.
The public counter uses NoAuth + BasicWallet. Anyone can act on it. Use only
test tokens.

```bash
bash scripts/journey.sh artifacts
# Set VITE_MIDEN_COUNTER_ADDRESS=<printed counter ID> in frontend-template/.env.local
(cd frontend-template && yarn dev)
```

Refresh both packages after the Testnet build. Open the Vite URL (normally
localhost:5173) and check that the count reads 1 and becomes 2 once both
transactions commit. The browser uses its local WebClient and Testnet remote
proving without a wallet extension. Custom RPCs require matching faucet and
prover settings.
Restart Vite after changing environment variables. For an isolated browser
store, set a distinct, stable `VITE_MIDEN_STORE_NAME` per workspace and chain.
Keep the original origin, profile, network and store name to reopen existing
data. Read the [upgrade notes](https://github.com/0xMiden/frontend-template/blob/ea5778e7b3593096d3e4c9e10571211d025287bd/README.md#upgrading-an-existing-browser-profile)
before using an older profile.

## Recover from a failed stage

| Symptom | Check and next action |
| --- | --- |
| Missing binary / source directory | Initialize pinned submodules and run `bash setup.sh` |
| Old midenup rejects manifest or migration | Upgrade midenup; preserve existing home/state. A fresh task-local `MIDENUP_HOME` avoids destructive reset |
| Rust MSRV error using stable | Run `bash scripts/journey.sh contracts` with rustup to select host Rust 1.100.1 and the pinned guest nightly |
| Package parse/version error | Rebuild under channel 0.17.0 and copy both fresh format-7 MASPs |
| Counter unconfigured/not found | Supply deployed public compatible ID on the same chain; restart Vite |
| Funding wait / expired challenge | Inspect account registration, funding note ID and sync state; bounded timeout is not cancellation |
| Browser recursive WASM error | Serialize direct calls; do not wrap mutation hooks in nested locks |
| RPC version/genesis rejection | Align client/node/prover/transport and fresh disposable state; do not overwrite real keys |
| Hook says checks passed | Inspect every stage; unit/build success does not prove browser or local-node completion |

## What the evidence establishes

Run `python3 -m unittest discover -s tests -v` to check the stage boundaries,
toolchain selection and state guards. Keep the MockChain result, local
`report.json` and logs, and frontend test and build output with your review.
The wrong-count check must fail only after both transactions commit.

Fresh Testnet funding, browser interaction, wallet-extension use, fee-charging
local admission, private-note transport and network account upgrades require
separate evidence. A faucet response alone does not establish note consumption
or a confirmed balance.
