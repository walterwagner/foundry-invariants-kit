// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ReferenceShareVault
/// @notice Minimal virtual-offset share vault used to demonstrate stateful invariant testing.
/// @dev Uses virtual shares/assets offset (+1e3 / +1) to defend against first-depositor inflation
///      and rounds against the user on both deposit (floor) and redeem (floor).
contract ReferenceShareVault {
    error ZeroAmount();
    error InsufficientShares();

    uint256 internal constant VIRTUAL_SHARES = 1000;
    uint256 internal constant VIRTUAL_ASSETS = 1;

    uint256 public totalAssets;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;

    function previewDeposit(uint256 assets) public view returns (uint256) {
        return (assets * (totalSupply + VIRTUAL_SHARES)) / (totalAssets + VIRTUAL_ASSETS);
    }

    function previewRedeem(uint256 shares) public view returns (uint256) {
        return (shares * (totalAssets + VIRTUAL_ASSETS)) / (totalSupply + VIRTUAL_SHARES);
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        if (assets == 0) revert ZeroAmount();
        shares = previewDeposit(assets);
        if (shares == 0) revert ZeroAmount();

        totalAssets += assets;
        totalSupply += shares;
        balanceOf[receiver] += shares;
    }

    function redeem(uint256 shares, address owner) external returns (uint256 assets) {
        if (shares == 0) revert ZeroAmount();
        if (balanceOf[owner] < shares) revert InsufficientShares();

        assets = previewRedeem(shares);
        balanceOf[owner] -= shares;
        totalSupply -= shares;
        totalAssets -= assets;
    }

    /// @notice Simulates protocol yield accrual without minting additional shares.
    function accrueYield(uint256 yieldAssets) external {
        if (yieldAssets == 0) revert ZeroAmount();
        totalAssets += yieldAssets;
    }
}
