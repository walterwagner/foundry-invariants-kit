// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ActorSet
/// @notice Deterministic bounded actor set for stateful Foundry invariant handlers.
/// @dev Prevents address-space fragmentation during long fuzzing campaigns while
///      enabling O(1) membership checks and full enumeration for supply conservation checks.
library ActorSet {
    error EmptyActorSet();
    error ZeroActorAddress();

    struct Set {
        address[] list;
        mapping(address => bool) saved;
    }

    function add(Set storage self, address actor) internal returns (bool added) {
        if (actor == address(0)) revert ZeroActorAddress();
        if (self.saved[actor]) return false;
        self.saved[actor] = true;
        self.list.push(actor);
        return true;
    }

    function contains(Set storage self, address actor) internal view returns (bool) {
        return self.saved[actor];
    }

    function count(Set storage self) internal view returns (uint256) {
        return self.list.length;
    }

    function at(Set storage self, uint256 index) internal view returns (address) {
        return self.list[index];
    }

    function pick(Set storage self, uint256 seed) internal view returns (address) {
        uint256 len = self.list.length;
        if (len == 0) revert EmptyActorSet();
        return self.list[seed % len];
    }

    function addresses(Set storage self) internal view returns (address[] memory) {
        return self.list;
    }
}
