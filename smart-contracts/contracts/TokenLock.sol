// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract TokenLock is ReentrancyGuard, Ownable {
    IERC20 public immutable token;
    
    // Mapping to track locked amounts
    mapping(address => uint256) public lockedAmounts;
    mapping(bytes32 => bool) public processedLocks;
    
    // Events
    event TokensLocked(
        address indexed user,
        uint256 amount,
        bytes32 indexed lockId,
        uint256 timestamp
    );
    
    event TokensUnlocked(
        address indexed user,
        uint256 amount,
        bytes32 indexed lockId
    );
    
    constructor(address _token) {
        token = IERC20(_token);
    }
    
    function lockTokens(uint256 amount, bytes32 lockId) external nonReentrant {
        require(amount > 0, "Amount must be greater than 0");
        require(!processedLocks[lockId], "Lock ID already processed");
        
        // Transfer tokens from user to contract
        require(
            token.transferFrom(msg.sender, address(this), amount),
            "Token transfer failed"
        );
        
        // Update state
        lockedAmounts[msg.sender] += amount;
        processedLocks[lockId] = true;
        
        emit TokensLocked(msg.sender, amount, lockId, block.timestamp);
    }
    
    function unlockTokens(uint256 amount, bytes32 lockId) external nonReentrant {
        require(amount > 0, "Amount must be greater than 0");
        require(lockedAmounts[msg.sender] >= amount, "Insufficient locked balance");
        
        // Update state
        lockedAmounts[msg.sender] -= amount;
        
        // Transfer tokens back to user
        require(
            token.transfer(msg.sender, amount),
            "Token transfer failed"
        );
        
        emit TokensUnlocked(msg.sender, amount, lockId);
    }
    
    function getLockedAmount(address user) external view returns (uint256) {
        return lockedAmounts[user];
    }
}