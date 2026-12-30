// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title GhostLedger
/// @notice Ghost accounting state for verifying value conservation across vault/pool handlers.
library GhostLedger {
    struct Ledger {
        uint256 totalDeposited;
        uint256 totalWithdrawn;
        uint256 totalYieldAccrued;
        uint256 totalFeesAccrued;
        uint256 callCount;
        mapping(address => uint256) actorDeposited;
        mapping(address => uint256) actorWithdrawn;
    }

    function recordDeposit(Ledger storage self, address actor, uint256 assets) internal {
        self.totalDeposited += assets;
        self.actorDeposited[actor] += assets;
        self.callCount += 1;
    }

    function recordWithdraw(Ledger storage self, address actor, uint256 assets) internal {
        self.totalWithdrawn += assets;
        self.actorWithdrawn[actor] += assets;
        self.callCount += 1;
    }

    function recordYield(Ledger storage self, uint256 yieldAssets) internal {
        self.totalYieldAccrued += yieldAssets;
        self.callCount += 1;
    }

    function recordFee(Ledger storage self, uint256 feeAssets) internal {
        self.totalFeesAccrued += feeAssets;
        self.callCount += 1;
    }

    /// @notice Returns net inflows (deposits + yield) minus withdrawals, clamped at zero.
    function expectedAssetsFloor(Ledger storage self) internal view returns (uint256) {
        uint256 inflows = self.totalDeposited + self.totalYieldAccrued;
        if (self.totalWithdrawn >= inflows) return 0;
        return inflows - self.totalWithdrawn;
    }

    /// @notice Returns true if total withdrawals never exceeded total inflows (no value created out of thin air).
    function withdrawalsWithinInflows(Ledger storage self) internal view returns (bool) {
        return self.totalWithdrawn <= self.totalDeposited + self.totalYieldAccrued;
    }
}
