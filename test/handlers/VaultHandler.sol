// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ActorSet} from "../../src/ActorSet.sol";
import {GhostLedger} from "../../src/GhostLedger.sol";
import {VaultInvariants} from "../../src/VaultInvariants.sol";
import {ReferenceShareVault} from "../mocks/ReferenceShareVault.sol";
import {TestBase} from "../utils/Cheatcodes.sol";

/// @title VaultHandler
/// @notice Bounded multi-actor handler exercising ReferenceShareVault during invariant runs.
contract VaultHandler is TestBase {
    using ActorSet for ActorSet.Set;
    using GhostLedger for GhostLedger.Ledger;

    ReferenceShareVault public immutable vault;

    ActorSet.Set internal _actors;
    GhostLedger.Ledger internal _ledger;

    uint256 public lastPriceAssets;
    uint256 public lastPriceShares;
    bool public violatedNoFreeShares;
    bool public violatedNoZeroShareDrain;
    bool public violatedRoundTrip;
    bool public violatedMonotonicPrice;

    uint256 public oraclePrice = 1e18;
    uint256 public oracleUpdatedAt;

    constructor(ReferenceShareVault vault_) {
        vault = vault_;
        _actors.add(address(0xA11CE));
        _actors.add(address(0xB0B));
        _actors.add(address(0xCA701));
        _actors.add(address(0xDA7E));
        oracleUpdatedAt = block.timestamp;
    }

    function deposit(uint256 actorSeed, uint256 rawAssets) external {
        address actor = _actors.pick(actorSeed);
        uint256 assets = _bound(rawAssets, 1e6, 1e24);

        uint256 prevA = vault.totalAssets();
        uint256 prevS = vault.totalSupply();

        uint256 previewShares = vault.previewDeposit(assets);
        if (previewShares == 0) return;

        vm.prank(actor);
        uint256 shares = vault.deposit(assets, actor);
        _ledger.recordDeposit(actor, assets);

        if (!VaultInvariants.noFreeShares(assets, shares)) {
            violatedNoFreeShares = true;
        }

        uint256 immediateRedeem = vault.previewRedeem(shares);
        if (!VaultInvariants.roundTripNoProfit(assets, immediateRedeem)) {
            violatedRoundTrip = true;
        }

        _checkPriceMonotonicity(prevA, prevS);
    }

    function redeem(uint256 actorSeed, uint256 shareFraction) external {
        address actor = _actors.pick(actorSeed);
        uint256 bal = vault.balanceOf(actor);
        if (bal == 0) return;

        uint256 shares = _bound(shareFraction, 1, bal);
        uint256 prevA = vault.totalAssets();
        uint256 prevS = vault.totalSupply();

        vm.prank(actor);
        uint256 assetsOut = vault.redeem(shares, actor);
        _ledger.recordWithdraw(actor, assetsOut);

        if (!VaultInvariants.noZeroShareDrain(shares, assetsOut)) {
            violatedNoZeroShareDrain = true;
        }

        _checkPriceMonotonicity(prevA, prevS);
    }

    function accrueYield(uint256 rawYield) external {
        uint256 yieldAssets = _bound(rawYield, 1, 1e21);
        uint256 prevA = vault.totalAssets();
        uint256 prevS = vault.totalSupply();

        vault.accrueYield(yieldAssets);
        _ledger.recordYield(yieldAssets);

        _checkPriceMonotonicity(prevA, prevS);
    }

    function updateOracle(uint256 timeStep, uint256 rawBpsDelta, bool positive) external {
        uint256 step = _bound(timeStep, 1, 1800);
        vm.warp(block.timestamp + step);

        uint256 deltaBps = _bound(rawBpsDelta, 0, 150); // <= 1.5% step
        uint256 base = 1e18;
        uint256 offset = (base * deltaBps) / 10_000;
        oraclePrice = positive ? (base + offset) : (base - offset);
        oracleUpdatedAt = block.timestamp;
    }

    function _checkPriceMonotonicity(uint256 prevA, uint256 prevS) internal {
        uint256 currA = vault.totalAssets();
        uint256 currS = vault.totalSupply();
        // Virtual-offset ERC-4626 exchange rate (assets + 1) / (shares + 1_000) is strictly non-decreasing.
        if (!VaultInvariants.sharePriceNonDecreasing(
                prevA + 1, prevS + 1000, currA + 1, currS + 1000, 0
            )) {
            violatedMonotonicPrice = true;
        }
        lastPriceAssets = currA;
        lastPriceShares = currS;
    }

    function actors() external view returns (address[] memory) {
        return _actors.addresses();
    }

    function expectedAssetsFloor() external view returns (uint256) {
        return _ledger.expectedAssetsFloor();
    }

    function withdrawalsWithinInflows() external view returns (bool) {
        return _ledger.withdrawalsWithinInflows();
    }
}
