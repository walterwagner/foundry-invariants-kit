// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ActorSet} from "../src/ActorSet.sol";
import {GhostLedger} from "../src/GhostLedger.sol";
import {VaultInvariants} from "../src/VaultInvariants.sol";
import {OracleBounds} from "../src/OracleBounds.sol";
import {TestBase} from "./utils/Cheatcodes.sol";

contract LibrariesTest is TestBase {
    using ActorSet for ActorSet.Set;
    using GhostLedger for GhostLedger.Ledger;

    ActorSet.Set internal set;
    GhostLedger.Ledger internal ledger;

    function test_ActorSetDeduplicatesAndPicks() public {
        _assertTrue(set.add(address(0x1)), "first add should succeed");
        _assertTrue(!set.add(address(0x1)), "duplicate add should return false");
        _assertTrue(set.add(address(0x2)), "second add should succeed");
        _assertEq(set.count(), 2, "count should be 2");
        _assertTrue(set.contains(address(0x1)), "should contain actor 1");
        _assertTrue(set.pick(0) == address(0x1), "seed 0 picks actor 1");
        _assertTrue(set.pick(3) == address(0x2), "seed 3 picks actor 2");
    }

    function test_ActorSetRevertsOnZeroAddressAndEmptyPick() public {
        vm.expectRevert(ActorSet.ZeroActorAddress.selector);
        this.callAddZero();

        vm.expectRevert(ActorSet.EmptyActorSet.selector);
        this.callPickEmpty();
    }

    function callAddZero() external {
        set.add(address(0));
    }

    function callPickEmpty() external view returns (address) {
        return set.pick(0);
    }

    function test_GhostLedgerAccountingFloor() public {
        ledger.recordDeposit(address(0x1), 1000);
        ledger.recordYield(200);
        ledger.recordWithdraw(address(0x1), 500);
        _assertEq(ledger.expectedAssetsFloor(), 700, "floor should be 700");
        _assertTrue(ledger.withdrawalsWithinInflows(), "withdrawals within inflows");

        ledger.recordWithdraw(address(0x1), 800);
        _assertEq(ledger.expectedAssetsFloor(), 0, "floor clamps at 0");
        _assertTrue(!ledger.withdrawalsWithinInflows(), "over-withdrawal must be detected");
    }

    function test_VaultInvariantsEdgeCases() public pure {
        _assertTrue(VaultInvariants.isSolvent(100, 100), "exact solvency");
        _assertTrue(!VaultInvariants.isSolvent(99, 100), "insolvency detected");
        _assertTrue(VaultInvariants.roundTripNoProfit(100, 99), "rounding against user ok");
        _assertTrue(!VaultInvariants.roundTripNoProfit(100, 101), "free profit detected");
        _assertTrue(!VaultInvariants.noFreeShares(0, 1), "free shares detected");
        _assertTrue(!VaultInvariants.noZeroShareDrain(0, 1), "zero-share drain detected");
        _assertTrue(
            VaultInvariants.sharePriceNonDecreasing(1000, 1000, 1050, 1000, 0), "price increase ok"
        );
        _assertTrue(
            !VaultInvariants.sharePriceNonDecreasing(1000, 1000, 990, 1000, 0),
            "price drop detected with 0 tolerance"
        );
    }

    function test_OracleBoundsFreshnessDeviationAndSequencer() public pure {
        _assertTrue(OracleBounds.isFresh(1000, 900, 300), "within staleness");
        _assertTrue(!OracleBounds.isFresh(1000, 600, 300), "stale timestamp rejected");
        _assertTrue(!OracleBounds.isFresh(1000, 1001, 300), "future timestamp rejected");
        _assertTrue(!OracleBounds.isFresh(1000, 0, 300), "zero timestamp rejected");

        _assertTrue(OracleBounds.withinDeviationBps(102e16, 100e16, 200), "2% within 200 bps");
        _assertTrue(!OracleBounds.withinDeviationBps(103e16, 100e16, 200), "3% exceeds 200 bps");
        _assertTrue(!OracleBounds.withinDeviationBps(0, 100e16, 200), "zero price rejected");

        _assertTrue(OracleBounds.sequencerGraceElapsed(5000, false, 1000, 3600), "grace elapsed");
        _assertTrue(
            !OracleBounds.sequencerGraceElapsed(4600, false, 1000, 3600),
            "exact boundary still inside grace"
        );
        _assertTrue(
            !OracleBounds.sequencerGraceElapsed(5000, true, 1000, 3600), "sequencer down rejected"
        );
    }
}
