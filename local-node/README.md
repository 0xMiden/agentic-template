# Disposable counter node

Run from the repository root after `bash scripts/journey.sh contracts`:

```bash
MIDEN_ALLOW_LOCAL=1 bash scripts/journey.sh local
```

This starts a new fee-free loopback chain, executes the counter's publish/consume
flow with local proving, checks both commitments and the final count, then
stops only its own uniquely named Docker Compose project. It preserves all
existing state. Use Docker with Compose, Python 3 and rustup with host Rust 1.100.1.

Node, validator, ntx-builder, prover and `miden-genesis` use digest-pinned
v0.18.4 images. The host validator uses Rust client and SQLite store 0.19.1.
The [Rust SDK lockfile](https://github.com/0xMiden/rust-sdk/blob/v0.19.1/Cargo.lock)
selects the node version. Startup follows its
[test helper](https://github.com/0xMiden/rust-sdk/blob/v0.19.1/scripts/start-test-node.sh)
and the node's [genesis setup](https://github.com/0xMiden/node/blob/v0.18.4/compose/bootstrap.yml).
The [validator fixtures](fixtures/README.md) are public and insecure.

RPC port 58291 and HTTP health port 58292 bind only to 127.0.0.1. Other component ports
stay inside the container. Port forwarding may take a moment to stop.
Use a fresh pair of ports to run the failure check immediately.

```bash
python3 scripts/local_node.py --rpc-port 59291 --health-port 59292 --expected-count 2
```

The command intentionally returns nonzero after confirming both commits,
because one increment produces 1. The Rust binary also rejects external RPC,
existing client state and fee-charging chains. Unavailable RPC returns nonzero.

Each run writes `local-node-runs/<id>/report.json`, `validator.log` and
`node.log`. JSON fields include `kind: real-local-node`, `node_ready`,
`validator_exit_code`, `node_error_count`, `node_stopped` and `passed`.
Containers, networks, chain state and client keys remain for inspection.
Use the recorded Compose project ID for cleanup under your own cleanup policy;
this runner stops services but never deletes state.

The check covers only the public fee-free counter. It does not establish
fee-funded admission, private-note transport, browser/wallet use, Playground
USDCx minting or network account upgrades. Genesis creates only disposable
local assets; no mainnet/testnet or valuable transactions are involved.
