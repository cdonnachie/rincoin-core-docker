# Rincoin Core in Docker

`rincoind` and `rincoin-cli` from a [Rincoin Core](https://github.com/Rin-coin/rincoin) release, for amd64 and arm64. It is the node behind the Rincoin Core app for umbrelOS.

It follows the Rincoin chain of the 1.2 releases from the original repository ([rincoin.tech](https://www.rincoin.tech/)). That chain and the one of Rincoin Core 1.1.0 ("Rincoin Classic") share their history up to block 840,009.

## The build

The image takes the release's plain Linux tarball for the target (`x86_64-linux-gnu` or `aarch64-linux-gnu`, not the `-ubuntu24` builds) and checks it against the digest pinned in the Dockerfile, so a replaced release asset fails the build instead of producing a different node. The runtime image is Debian bookworm-slim with `tini`, and the build runs both programs once so that a missing library fails it.

```sh
docker buildx build --platform linux/amd64,linux/arm64 -t rincoin-core:1.2.1 .
```

A new release needs `RIN_VERSION` and both digests changed; the digests are in the release's `SHA256SUMS.txt`.

The `Publish image` workflow builds both platforms and pushes `ghcr.io/<owner>/rincoin-core:<version>`.

## Running

```sh
docker run -d -p 9555:9555 -v rin:/data/rincoin \
  -e RPC_USER=rin -e RPC_PASS=change-me ghcr.io/cdonnachie/rincoin-core:1.2.1
```

The container writes `rincoin.conf` from the environment at each start and appends `user.conf` from the data directory, which is created once with a memory setting. Arguments after the image name go to `rincoind` on its first start.

| Variable | Default | Meaning |
|---|---|---|
| `RIN_NETWORK` | `main` | `main`, `test` or `regtest` |
| `RPC_USER`, `RPC_PASS` | required | RPC credentials |
| `P2P_PORT`, `RPC_PORT` | 9555, 9556 (testnet 19555, 19556; regtest 29555, 29556) | Ports |
| `RPC_ALLOW` | none | A subnet allowed to use RPC, besides localhost |
| `SETTINGS_FILE` | `/data/settings/settings.conf` | Settings a dashboard may write: `listen`, `maxconnections`, `maxuploadtarget`, `blocksonly`, `dbcache` and `maxmempool`, plain numbers only |

`rincoin-cli` in the container already points at the data directory: `docker exec NAME rincoin-cli getblockchaininfo`.

Stopping the node over RPC restarts it with the current settings, which is how a settings page applies them; stopping the container stops it for good.

## Mining

Rincoin is mined with RinHash (BLAKE3, then Argon2d, then SHA3-256) on CPUs. `getblocktemplate` must be called with the rules `["mweb", "segwit"]`; MWEB has never been active on the main network, so templates carry no MWEB data. The Rincoin Solo Pool app takes its work from this node.

## Licence

MIT, as Rincoin Core.
