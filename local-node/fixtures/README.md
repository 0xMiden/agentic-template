# Public validator fixture

`storage-key.bundle` is the public, deliberately insecure validator 1 test
bundle from [rust-sdk v0.19.1](https://github.com/0xMiden/rust-sdk/blob/v0.19.1/scripts/testdata/insecure-golden-storage-key/storage-key.bundle).
It is byte-for-byte identical to [node v0.18.4's fixture](https://github.com/0xMiden/node/blob/v0.18.4/scripts/testdata/insecure-storage-key/validator-1/storage-key.bundle).
Its SHA-256 is `af854a120a18cf741ad658ffdb331d91c61fa6c39a7e9d531a79d892e6fbb06c`.

The bundle contains the epoch, setup context, public key set and one test share.
The signing and encryption keys in `node.py` are also public fixtures from the
[Rust SDK's test helper](https://github.com/0xMiden/rust-sdk/blob/v0.19.1/scripts/start-test-node.sh#L190-L199).
Use these fixtures only on new disposable chains, never for deployed networks or valuable assets.
