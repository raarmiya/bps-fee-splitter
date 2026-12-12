// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Basis Point Fee Splitter
/// @notice Splits incoming ether among configured recipients using basis points.
/// @dev Shares live in a storage mapping; the owner configures them before any split.
contract FeeSplitter {
    /// @notice Denominator used for basis point math.
    uint256 public constant BPS_DENOMINATOR = 10_000;
    /// @notice Maximum number of recipients accepted by {setShares}.
    uint256 public constant MAX_RECIPIENTS = 64;

    /// @notice Current administrator.
    address public owner;
    /// @notice Sum of every configured share in basis points.
    uint256 public totalShares;

    mapping(address => uint256) private _shares;
    mapping(address => bool) private _isRecipient;
    address[] private _recipients;
    bool private _entered;

    /// @notice Emitted when a single share changes.
    event SharesUpdated(address indexed account, uint256 previousBps, uint256 newBps);
    /// @notice Emitted after a distribution completes.
    event Split(address indexed caller, uint256 amount, uint256 recipientCount);
    /// @notice Emitted for every transfer made during a split.
    event Payout(address indexed recipient, uint256 amount);
    /// @notice Emitted when administration moves.
    event OwnerChanged(address indexed previousOwner, address indexed newOwner);

    error NotOwner(address caller);
    error ZeroAddress();
    error ZeroShare(address account);
    error InvalidTotal(uint256 total);
    error LengthMismatch(uint256 accounts, uint256 sharesLength);
    error DuplicateAccount(address account);
    error TooManyRecipients(uint256 count);
    error NoRecipients();
    error NoValue();
    error TransferFailed(address recipient, uint256 amount);
    error Reentrancy();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    modifier nonReentrant() {
        if (_entered) revert Reentrancy();
        _entered = true;
        _;
        _entered = false;
    }

    /// @param initialOwner Address allowed to configure shares.
    constructor(address initialOwner) {
        if (initialOwner == address(0)) revert ZeroAddress();
        owner = initialOwner;
        emit OwnerChanged(address(0), initialOwner);
    }

    /// @notice Accepts plain transfers and splits them immediately.
    receive() external payable {
        split();
    }

    /// @notice Splits `msg.value`, or the full balance when called without value.
    /// @return distributed Amount sent to recipients, including rounding dust.
    function split() public payable nonReentrant returns (uint256 distributed) {
        uint256 amount = msg.value;
        if (amount == 0) {
            amount = address(this).balance;
        }
        if (amount == 0) revert NoValue();
        if (totalShares != BPS_DENOMINATOR) revert InvalidTotal(totalShares);

        uint256 count = _recipients.length;
        if (count == 0) revert NoRecipients();

        uint256 sent;
        for (uint256 i = 0; i < count; i++) {
            address recipient = _recipients[i];
            uint256 payout = (amount * _shares[recipient]) / BPS_DENOMINATOR;
            if (payout == 0) continue;
            sent += payout;
            emit Payout(recipient, payout);
            (bool ok, ) = payable(recipient).call{value: payout}("");
            if (!ok) revert TransferFailed(recipient, payout);
        }

        uint256 dust = amount - sent;
        if (dust > 0) {
            address first = _recipients[0];
            emit Payout(first, dust);
            (bool ok, ) = payable(first).call{value: dust}("");
            if (!ok) revert TransferFailed(first, dust);
        }

        distributed = amount;
        emit Split(msg.sender, amount, count);
    }

    /// @notice Returns recipients, their shares, and the configured total.
    function shares()
        external
        view
        returns (address[] memory accounts, uint256[] memory bps, uint256 total)
    {
        accounts = _recipients;
        bps = new uint256[](accounts.length);
        for (uint256 i = 0; i < accounts.length; i++) {
            bps[i] = _shares[accounts[i]];
        }
        total = totalShares;
    }

    /// @notice Share assigned to a single account, in basis points.
    function shareOf(address account) external view returns (uint256) {
        return _shares[account];
    }

    /// @notice Number of configured recipients.
    function recipientCount() external view returns (uint256) {
        return _recipients.length;
    }

    /// @notice Computes payouts for `amount` without moving funds.
    function previewSplit(uint256 amount)
        public
        view
        returns (address[] memory accounts, uint256[] memory amounts)
    {
        accounts = _recipients;
        amounts = new uint256[](accounts.length);
        for (uint256 i = 0; i < accounts.length; i++) {
            amounts[i] = (amount * _shares[accounts[i]]) / BPS_DENOMINATOR;
        }
    }

    /// @notice Replaces every share in one call. The new total must equal 10,000 bps.
    /// @param accounts Recipient addresses, unique and non-zero.
    /// @param bpsList Share per recipient in basis points, matching `accounts` order.
    function setShares(address[] calldata accounts, uint256[] calldata bpsList) external onlyOwner {
        if (accounts.length != bpsList.length) revert LengthMismatch(accounts.length, bpsList.length);
        if (accounts.length > MAX_RECIPIENTS) revert TooManyRecipients(accounts.length);

        uint256 previousCount = _recipients.length;
        for (uint256 i = 0; i < previousCount; i++) {
            address previous = _recipients[i];
            emit SharesUpdated(previous, _shares[previous], 0);
            delete _shares[previous];
            delete _isRecipient[previous];
        }
        delete _recipients;

        uint256 total;
        for (uint256 i = 0; i < accounts.length; i++) {
            address account = accounts[i];
            if (account == address(0)) revert ZeroAddress();
            if (_isRecipient[account]) revert DuplicateAccount(account);
            if (bpsList[i] == 0) revert ZeroShare(account);
            _isRecipient[account] = true;
            _shares[account] = bpsList[i];
            _recipients.push(account);
            total += bpsList[i];
            emit SharesUpdated(account, 0, bpsList[i]);
        }
        if (total != BPS_DENOMINATOR) revert InvalidTotal(total);
        totalShares = total;
    }

    /// @notice Moves administration to `newOwner`.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        emit OwnerChanged(owner, newOwner);
        owner = newOwner;
    }
}
