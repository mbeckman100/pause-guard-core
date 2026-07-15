// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PauseGuard
/// @notice Minimal execution guard for state-changing calls with global and selector-scoped pauses.
/// @dev Admin controls are intentionally not gated so emergency recovery remains available while paused.
contract PauseGuard {
    address private _admin;
    address private _pendingAdmin;
    bool private _paused;
    mapping(bytes4 => bool) private _pausedSelectors;
    mapping(bytes32 => uint256) private _records;

    /// @notice Emitted when the global guard is engaged.
    event Paused(address indexed account);

    /// @notice Emitted when the global guard is released.
    event Unpaused(address indexed account);

    /// @notice Emitted when a function selector is paused.
    event SelectorPaused(bytes4 indexed selector, address indexed account);

    /// @notice Emitted when a function selector is unpaused.
    event SelectorUnpaused(bytes4 indexed selector, address indexed account);

    /// @notice Emitted when an admin transfer is proposed.
    event AdminTransferStarted(address indexed currentAdmin, address indexed pendingAdmin);

    /// @notice Emitted when a pending admin transfer is cancelled.
    event AdminTransferCancelled(address indexed currentAdmin);

    /// @notice Emitted when admin control is transferred.
    event AdminTransferred(address indexed previousAdmin, address indexed newAdmin);

    /// @notice Emitted when a record is written.
    event RecordUpdated(bytes32 indexed key, uint256 previousValue, uint256 newValue, address indexed account);

    /// @notice Emitted when a record is cleared.
    event RecordCleared(bytes32 indexed key, uint256 previousValue, address indexed account);

    /// @notice Reverts when the caller is not the current admin.
    error NotAdmin(address caller);

    /// @notice Reverts when a required address is zero.
    error ZeroAddress();

    /// @notice Reverts when the global guard is already engaged.
    error AlreadyPaused();

    /// @notice Reverts when the global guard is already released.
    error NotPaused();

    /// @notice Reverts when a selector is already paused.
    error SelectorAlreadyPaused(bytes4 selector);

    /// @notice Reverts when a selector is already active.
    error SelectorNotPaused(bytes4 selector);

    /// @notice Reverts when a guarded call runs during a global pause.
    error GlobalPauseActive();

    /// @notice Reverts when a guarded call runs while its selector is paused.
    error SelectorPauseActive(bytes4 selector);

    /// @notice Reverts when a record write does not change the stored value.
    error RecordUnchanged(bytes32 key);

    /// @notice Reverts when batch input lengths differ.
    error LengthMismatch(uint256 keysLength, uint256 valuesLength);

    /// @notice Restricts a function to the current admin.
    modifier onlyAdmin() {
        if (msg.sender != _admin) revert NotAdmin(msg.sender);
        _;
    }

    /// @notice Blocks execution when the global guard or the current selector guard is active.
    modifier whenNotPaused() {
        if (_paused) revert GlobalPauseActive();
        if (_pausedSelectors[msg.sig]) revert SelectorPauseActive(msg.sig);
        _;
    }

    constructor() {
        _admin = msg.sender;
        emit AdminTransferred(address(0), msg.sender);
    }

    /// @notice Returns the current admin address.
    function admin() external view returns (address) {
        return _admin;
    }

    /// @notice Returns the pending admin address, or zero when no transfer is pending.
    function pendingAdmin() external view returns (address) {
        return _pendingAdmin;
    }

    /// @notice Returns true when the global guard is engaged.
    function paused() external view returns (bool) {
        return _paused;
    }

    /// @notice Returns true when a specific function selector is paused.
    function selectorPaused(bytes4 selector) external view returns (bool) {
        return _pausedSelectors[selector];
    }

    /// @notice Returns pause flags for several selectors in one call.
    function pauseStates(bytes4[] calldata selectors) external view returns (bool[] memory states) {
        uint256 length = selectors.length;
        states = new bool[](length);
        for (uint256 i = 0; i < length; ++i) {
            states[i] = _pausedSelectors[selectors[i]];
        }
    }

    /// @notice Engages the global execution guard.
    function pause() external onlyAdmin {
        if (_paused) revert AlreadyPaused();
        _paused = true;
        emit Paused(msg.sender);
    }

    /// @notice Releases the global execution guard.
    function unpause() external onlyAdmin {
        if (!_paused) revert NotPaused();
        _paused = false;
        emit Unpaused(msg.sender);
    }

    /// @notice Pauses a single state-changing selector without pausing the whole contract.
    function pauseSelector(bytes4 selector) external onlyAdmin {
        if (_pausedSelectors[selector]) revert SelectorAlreadyPaused(selector);
        _pausedSelectors[selector] = true;
        emit SelectorPaused(selector, msg.sender);
    }

    /// @notice Re-activates a previously paused selector.
    function unpauseSelector(bytes4 selector) external onlyAdmin {
        if (!_pausedSelectors[selector]) revert SelectorNotPaused(selector);
        _pausedSelectors[selector] = false;
        emit SelectorUnpaused(selector, msg.sender);
    }

    /// @notice Starts a two-step admin transfer.
    function beginAdminTransfer(address nextAdmin) external onlyAdmin {
        if (nextAdmin == address(0)) revert ZeroAddress();
        _pendingAdmin = nextAdmin;
        emit AdminTransferStarted(msg.sender, nextAdmin);
    }

    /// @notice Cancels a pending admin transfer.
    function cancelAdminTransfer() external onlyAdmin {
        _pendingAdmin = address(0);
        emit AdminTransferCancelled(msg.sender);
    }

    /// @notice Accepts a pending admin transfer.
    function acceptAdminTransfer() external {
        if (msg.sender != _pendingAdmin) revert NotAdmin(msg.sender);
        address previous = _admin;
        _admin = msg.sender;
        _pendingAdmin = address(0);
        emit AdminTransferred(previous, msg.sender);
    }

    /// @notice Writes a record while the guard permits execution.
    function record(bytes32 key, uint256 value) external whenNotPaused {
        _writeRecord(key, value, msg.sender);
    }

    /// @notice Clears a record while the guard permits execution.
    function clear(bytes32 key) external whenNotPaused {
        uint256 previous = _records[key];
        if (previous == 0) revert RecordUnchanged(key);
        _records[key] = 0;
        emit RecordCleared(key, previous, msg.sender);
    }

    /// @notice Writes many records in one guarded call.
    function batchRecord(bytes32[] calldata keys, uint256[] calldata values) external whenNotPaused {
        uint256 length = keys.length;
        if (length != values.length) revert LengthMismatch(length, values.length);
        for (uint256 i = 0; i < length; ++i) {
            _writeRecord(keys[i], values[i], msg.sender);
        }
    }

    /// @notice Clears many records in one guarded call.
    function batchClear(bytes32[] calldata keys) external whenNotPaused {
        uint256 length = keys.length;
        for (uint256 i = 0; i < length; ++i) {
            bytes32 key = keys[i];
            uint256 previous = _records[key];
            if (previous == 0) revert RecordUnchanged(key);
            _records[key] = 0;
            emit RecordCleared(key, previous, msg.sender);
        }
    }

    /// @notice Returns the stored value for a record key.
    function recorded(bytes32 key) external view returns (uint256) {
        return _records[key];
    }

    /// @notice Returns true when a selector would be blocked by a selector-specific pause.
    function selectorBlocked(bytes4 selector) external view returns (bool) {
        return _pausedSelectors[selector];
    }

    function _writeRecord(bytes32 key, uint256 value, address account) private {
        uint256 previous = _records[key];
        if (previous == value) revert RecordUnchanged(key);
        _records[key] = value;
        emit RecordUpdated(key, previous, value, account);
    }
}
