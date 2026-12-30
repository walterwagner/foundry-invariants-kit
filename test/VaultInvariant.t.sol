// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {VaultInvariants} from "../src/VaultInvariants.sol";
import {OracleBounds} from "../src/OracleBounds.sol";
import {ReferenceShareVault} from "./mocks/ReferenceShareVault.sol";
import {VaultHandler} from "./handlers/VaultHandler.sol";
import {TestBase} from "./utils/Cheatcodes.sol";

/// @title VaultInvariantTest
/// @notice End-to-end stateful Foundry invariant suite using foundry-invariants-kit primitives.
contract VaultInvariantTest is TestBase {
    ReferenceShareVault internal vault;
    VaultHandler internal handler;
    address[] internal _targets;

    function setUp() public {
        vm.warp(1_700_000_000);
        vault = new ReferenceShareVault();
        handler = new VaultHandler(vault);
        _targets.push(address(handler));
    }

    /// @notice Native Foundry hook restricting invariant fuzzing to the bounded handler.
    function targetContracts() public view returns (address[] memory) {
        return _targets;
    }

    function invariant_solvencyAndValueConservation() public view {
        _assertTrue(
            handler.withdrawalsWithinInflows(), "total withdrawn exceeded deposits plus yield"
        );
        _assertTrue(
            VaultInvariants.isSolvent(vault.totalAssets(), handler.expectedAssetsFloor()),
            "vault assets dropped below ghost accounting floor"
        );
    }

    function invariant_shareSupplyEqualsSumOfActorBalances() public view {
        address[] memory list = handler.actors();
        uint256 sumShares;
        for (uint256 i = 0; i < list.length; i++) {
            sumShares += vault.balanceOf(list[i]);
        }
        _assertEq(sumShares, vault.totalSupply(), "sum(actor shares) != totalSupply");
    }

    function invariant_noFreeSharesOrZeroShareDrainsOrRoundTripProfit() public view {
        _assertTrue(!handler.violatedNoFreeShares(), "free shares minted");
        _assertTrue(!handler.violatedNoZeroShareDrain(), "zero-share asset drain");
        _assertTrue(!handler.violatedRoundTrip(), "deposit-then-redeem profit detected");
        _assertTrue(!handler.violatedMonotonicPrice(), "share price decreased unexpectedly");
    }

    function invariant_oracleStaysFreshAndBounded() public view {
        _assertTrue(
            OracleBounds.isFresh(block.timestamp, handler.oracleUpdatedAt(), 3600),
            "oracle price became stale"
        );
        _assertTrue(
            OracleBounds.withinDeviationBps(handler.oraclePrice(), 1e18, 200),
            "oracle price exceeded 200 bps circuit breaker"
        );
    }
}
