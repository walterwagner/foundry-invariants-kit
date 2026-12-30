// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal subset of Foundry Vm cheatcodes (zero external dependency harness).
interface Vm {
    function prank(address msgSender) external;
    function warp(uint256 newTimestamp) external;
    function expectRevert(bytes4 selector) external;
}

abstract contract TestBase {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    function _bound(uint256 x, uint256 min, uint256 max) internal pure returns (uint256) {
        require(min <= max, "bound: min > max");
        if (min == max) return min;
        uint256 span = max - min + 1;
        return min + (x % span);
    }

    function _assertTrue(bool cond, string memory reason) internal pure {
        require(cond, reason);
    }

    function _assertEq(uint256 a, uint256 b, string memory reason) internal pure {
        require(a == b, reason);
    }
}
