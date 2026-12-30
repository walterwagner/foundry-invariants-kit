# foundry-invariants-kit

[![CI](https://github.com/walterwagner/foundry-invariants-kit/actions/workflows/ci.yml/badge.svg)](https://github.com/walterwagner/foundry-invariants-kit/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/walterwagner/foundry-invariants-kit)](https://github.com/walterwagner/foundry-invariants-kit/releases)
[![Solidity](https://img.shields.io/badge/Solidity-%5E0.8.24-363636.svg)](foundry.toml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Zero-dependency Solidity (`^0.8.24`) primitives for writing deterministic **Foundry stateful invariant suites** for DeFi vaults, accounting ledgers, and oracle consumers.

Includes a complete runnable reference campaign (`test/VaultInvariant.t.sol`) against a virtual-offset ERC-4626-style share vault.

## Included Libraries (`src/`)

| Library | Purpose |
| --- | --- |
| [`ActorSet.sol`](src/ActorSet.sol) | Bounded deterministic actor registry (`add`, `pick(seed)`, `contains`, `addresses`) to avoid address-space fragmentation during long fuzz runs. |
| [`GhostLedger.sol`](src/GhostLedger.sol) | Ghost accounting state tracking deposits, withdrawals, accrued yield, fees, and net solvency floor (`expectedAssetsFloor`, `withdrawalsWithinInflows`). |
| [`VaultInvariants.sol`](src/VaultInvariants.sol) | Pure ERC-4626-style mathematical assertions: solvency, round-trip no-profit, no free shares, no zero-share drains, and cross-multiplied share-price monotonicity. |
| [`OracleBounds.sol`](src/OracleBounds.sol) | Price-feed freshness (`isFresh`), basis-points circuit-breaker deviation (`withinDeviationBps`), and L2 sequencer grace-period checks (`sequencerGraceElapsed`). |

## Installation

```bash
forge install walterwagner/foundry-invariants-kit
```

Because `src/` has zero transitive dependencies, importing any library will not clash with your existing `forge-std` or OpenZeppelin versions.

## Quick Start

```solidity
import {ActorSet} from "foundry-invariants-kit/ActorSet.sol";
import {GhostLedger} from "foundry-invariants-kit/GhostLedger.sol";
import {VaultInvariants} from "foundry-invariants-kit/VaultInvariants.sol";
import {OracleBounds} from "foundry-invariants-kit/OracleBounds.sol";
```

Run the included unit tests and stateful invariant campaign locally:

```bash
forge fmt --check
forge test -vv
```

## License

MIT — see [LICENSE](LICENSE).
