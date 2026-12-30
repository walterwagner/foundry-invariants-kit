// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title VaultInvariants
/// @notice Pure mathematical assertions for ERC-4626-style share vaults.
library VaultInvariants {
    /// @notice Checks that vault backing covers or exceeds the expected accounting floor.
    function isSolvent(uint256 actualAssets, uint256 expectedFloor) internal pure returns (bool) {
        return actualAssets >= expectedFloor;
    }

    /// @notice Verifies protocol-favoring rounding on deposit/redeem conversions:
    ///         depositing `assets` for `shares` and immediately redeeming `shares` must never return more than `assets`.
    function roundTripNoProfit(uint256 depositedAssets, uint256 redeemedAssets)
        internal
        pure
        returns (bool)
    {
        return redeemedAssets <= depositedAssets;
    }

    /// @notice Verifies that minting positive shares requires positive assets (prevents free-share bugs).
    function noFreeShares(uint256 assetsIn, uint256 sharesOut) internal pure returns (bool) {
        return !(assetsIn == 0 && sharesOut > 0);
    }

    /// @notice Verifies that withdrawing positive assets burns positive shares (prevents zero-share drains).
    function noZeroShareDrain(uint256 sharesBurned, uint256 assetsOut)
        internal
        pure
        returns (bool)
    {
        return !(sharesBurned == 0 && assetsOut > 0);
    }

    /// @notice Verifies exchange rate (assets per share) did not decrease beyond an allowed rounding tolerance.
    /// @dev Compares `prevAssets / prevShares <= currAssets / currShares` using cross-multiplication
    ///      to avoid precision loss, allowing `toleranceBps` downward drift if fees/slashing apply.
    function sharePriceNonDecreasing(
        uint256 prevAssets,
        uint256 prevShares,
        uint256 currAssets,
        uint256 currShares,
        uint256 toleranceBps
    ) internal pure returns (bool) {
        if (prevShares == 0 || currShares == 0) return true;
        if (toleranceBps >= 10_000) return true;
        uint256 lhs = prevAssets * currShares * (10_000 - toleranceBps);
        uint256 rhs = currAssets * prevShares * 10_000;
        return rhs >= lhs;
    }
}
