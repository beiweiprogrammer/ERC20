// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/HomeworkERC20.sol";
import "../src/MaliciousSpender.sol";

contract HomeworkERC20Test is Test {
    HomeworkERC20 token;

    // 测试用地址
    address user1 = address(0x1);
    address user2 = address(0x2);
    address user3 = address(0x3);
    MaliciousSpender maliciousSpender;

    function setUp() public {
        // 初始化 ERC20，总量 1000 ether
        token = new HomeworkERC20("test_token","111",1000 ether,10000 ether);

        // 给 user1 转一些初始余额
        token.transfer(user1, 500 ether);
        maliciousSpender = new MaliciousSpender(address(token), user1);
    }
    function testTransferSuccess() public { 
        vm.prank(user1);
        bool success = token.transfer(user2, 100 ether);
        assertTrue(success);
        assertEq(token.balanceOf(user1), 400 ether);
        assertEq(token.balanceOf(user2), 100 ether);
     }
    function testTransferFailInsufficientBalance() public {
        vm.prank(user1);
        vm.expectRevert();
        token.transfer(user2, 600 ether);
     }
    function testTransferFailToZero() public {
        vm.prank(user1);
        vm.expectRevert();
        token.transfer(address(0), 100 ether);
    }
    function testApproveAndTransferFrom() public { 
        vm.prank(user1);
        bool approved = token.approve(user3, 200 ether);
        assertTrue(approved);
        assertEq(token.allowance(user1,user3), 200 ether);
        vm.prank(user3);
        bool transferedFrom = token.transferFrom(user1, user2, 150 ether);
        assertTrue(transferedFrom);
        assertEq(token.balanceOf(user1), 350 ether);
        assertEq(token.balanceOf(user2), 150 ether);
        assertEq(token.allowance(user1,user3), 50 ether);
    }
    function testTransferFromFailNoAllowance() public { 
        vm.prank(user3);
        vm.expectRevert();
        token.transferFrom(user1, user2, 100 ether);
    }
    function testTransferFromOverAllowance() public { 
        vm.prank(user1);
        token.approve(user3, 50 ether);
        vm.prank(user3);
        vm.expectRevert();
        token.transferFrom(user1, user2, 100 ether);
    }
    function testIncreaseAllowance() public { 
        vm.prank(user1);
        bool approved = token.approve(user3, 100 ether);
        assertTrue(approved);
        vm.prank(user1);
        bool increased = token.increaseAllowance(user3, 50 ether);
        assertTrue(increased);
        assertEq(token.allowance(user1,user3), 150 ether);
    }
    function testDecreaseAllowance() public { 
        vm.prank(user1);
        bool approved = token.approve(user3, 100 ether);
        assertTrue(approved);
        vm.prank(user1);
        bool decreased = token.decreaseAllowance(user3, 50 ether);
        assertTrue(decreased);
        assertEq(token.allowance(user1,user3), 50 ether);
    }
    function testDecreaseAllowanceOver() public { 
        vm.prank(user1);
        bool approved = token.approve(user3, 100 ether);
        assertTrue(approved);
        vm.prank(user1);
        vm.expectRevert();
        token.decreaseAllowance(user3, 150 ether);
    }
    function testMint() public { 
        vm.prank(token.owner());
        token.mint(user2, 200 ether);
        assertEq(token.balanceOf(user2), 200 ether);
        assertEq(token.totalSupply(), 1200 ether);
    }
    function testBurn() public { 
        vm.prank(user1);
        token.burn(200 ether);
        assertEq(token.balanceOf(user1), 300 ether);
        assertEq(token.totalSupply(), 800 ether);
    }
    function testBurnOver() public {
        vm.prank(user1);
        vm.expectRevert();
        token.burn(600 ether);
    }
    function testDoubleApproval() public {
        vm.prank(user1);
        bool approved = token.approve(user3, 100 ether);
        assertTrue(approved);
        vm.prank(user1);
        vm.expectRevert();
        token.approve(user3, 50 ether);
    }
    function testDoubleApproval2() public {
        vm.prank(user1);
        bool approved = token.approve(user3, 100 ether);
        assertTrue(approved);
        vm.prank(user1);
        bool approved2 = token.approve(user3, 0 ether);
        assertTrue(approved2);
        vm.prank(user1);
        bool approved3 = token.approve(user3, 50 ether);
        assertTrue(approved3);
        assertEq(token.allowance(user1,user3), 50 ether);
    }
    function testPermitSuccess() public {
            // 生成签名
            uint256 privateKey = 0x123456789abcdef123456789abcdef123456789abcdef123456789abcdef1234;
            address owner_permit = vm.addr(privateKey);
            address spender = user3;
            uint256 value = 100;
            uint256 deadline = block.timestamp + 1 hours;
            uint256 nonce = token.nonces(owner_permit);
            bytes32 structHash = keccak256(abi.encode(
            token.PERMIT_TYPEHASH(),
            owner_permit,
            spender,
            value,
            nonce,
            deadline
        )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", token.DOMAIN_SEPARATOR(), structHash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, digest);
        token.permit(owner_permit, spender, value, deadline, v, r,s);
        assertEq(nonce, token.nonces(owner_permit) - 1);
        assertEq(token.allowance(owner_permit, spender), value);
    }
    function testPermitFailInvalidDeadline() public {
            // 生成签名
            uint256 privateKey = 0x123456789abcdef123456789abcdef123456789abcdef123456789abcdef1234;
            address owner_permit = vm.addr(privateKey);
            address spender = user3;
            uint256 value = 100;
            uint256 deadline = block.timestamp;
            vm.warp(block.timestamp + 1);
            uint256 nonce = token.nonces(owner_permit);
            bytes32 structHash = keccak256(abi.encode(
            token.PERMIT_TYPEHASH(),
            owner_permit,
            spender,
            value,
            nonce,
            deadline
        )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", token.DOMAIN_SEPARATOR(), structHash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, digest);
        vm.expectRevert();
        token.permit(owner_permit, spender, value, deadline, v, r,s);}
    function testPermitFailInvalidOwner() public {
            // 生成签名
            uint256 privateKey = 0x123456789abcdef123456789abcdef123456789abcdef123456789abcdef1234;
            uint256 privateKey2 = 0x123;
            address owner_permit = vm.addr(privateKey);
            address spender = user3;
            uint256 value = 100;
            uint256 deadline = block.timestamp;
            vm.warp(block.timestamp + 1);
            uint256 nonce = token.nonces(owner_permit);
            bytes32 structHash = keccak256(abi.encode(
            token.PERMIT_TYPEHASH(),
            owner_permit,
            spender,
            value,
            nonce,
            deadline
        )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", token.DOMAIN_SEPARATOR(), structHash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey2, digest);
        vm.expectRevert();
        token.permit(owner_permit, spender, value, deadline, v, r,s);}
    function testPermitDoubleAttack() public {
            // 生成签名
            uint256 privateKey = 0x123456789abcdef123456789abcdef123456789abcdef123456789abcdef1234;
            address owner_permit = vm.addr(privateKey);
            address spender = user3;
            uint256 value = 100;
            uint256 deadline = block.timestamp + 1 hours;
            uint256 nonce = token.nonces(owner_permit);
            bytes32 structHash = keccak256(abi.encode(
            token.PERMIT_TYPEHASH(),
            owner_permit,
            spender,
            value,
            nonce,
            deadline
        )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", token.DOMAIN_SEPARATOR(), structHash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, digest);
        token.permit(owner_permit, spender, value, deadline, v, r,s);
        vm.expectRevert();
        token.permit(owner_permit, spender, value, deadline, v, r,s);}
    }