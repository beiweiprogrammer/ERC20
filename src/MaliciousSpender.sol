// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./HomeworkERC20.sol";
contract MaliciousSpender {
    HomeworkERC20 public token;
    address public victim;
    constructor(address _token, address _victim) {
        token = HomeworkERC20(_token);
        victim = _victim;
    }
    function attack(uint256 amount) external {
        token.transferFrom(victim, address(this), amount);
    }
}