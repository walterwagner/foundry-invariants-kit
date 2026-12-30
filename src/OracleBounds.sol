// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title OracleBounds
/// @notice Defensive freshness, circuit-breaker deviation, and L2 sequencer grace-period checks.
library OracleBounds {
    uint256 internal constant BPS_DENOMINATOR = 10_000;

    /// @notice Ensures an oracle timestamp is neither from the future nor older than `maxStaleness`.
    function isFresh(uint256 nowTs, uint256 updatedAt, uint256 maxStaleness)
        internal
        pure
        returns (bool)
    {
        if (updatedAt == 0 || updatedAt > nowTs) return false;
        return (nowTs - updatedAt) <= maxStaleness;
    }

    /// @notice Ensures two positive prices do not diverge by more than `maxDeviationBps` relative to `referencePrice`.
    function withinDeviationBps(
        uint256 observedPrice,
        uint256 referencePrice,
        uint256 maxDeviationBps
    ) internal pure returns (bool) {
        if (observedPrice == 0 || referencePrice == 0) return false;
        uint256 diff = observedPrice >= referencePrice
            ? observedPrice - referencePrice
            : referencePrice - observedPrice;
        // Guard against overflow on large prices by dividing when needed.
        if (diff > type(uint256).max / BPS_DENOMINATOR) {
            return (diff / referencePrice) * BPS_DENOMINATOR <= maxDeviationBps;
        }
        return (diff * BPS_DENOMINATOR) <= (referencePrice * maxDeviationBps);
    }

    /// @notice Ensures an L2 sequencer is up and has remained up longer than `gracePeriod`.
    function sequencerGraceElapsed(
        uint256 nowTs,
        bool sequencerDown,
        uint256 startedAt,
        uint256 gracePeriod
    ) internal pure returns (bool) {
        if (sequencerDown || startedAt == 0 || startedAt > nowTs) return false;
        return (nowTs - startedAt) > gracePeriod;
    }
}
