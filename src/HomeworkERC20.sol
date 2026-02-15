// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
contract HomeworkERC20 {
    string public name;
    string public symbol;
    uint8 demcimals;
    uint256 public totalSupply;
    mapping (address => uint256) public balanceOf;
    address public owner;
    uint maxSupply;
    mapping (address => mapping (address=>uint256)) public allowance;
    mapping (address => uint256) public nonces;
    bytes32 public immutable DOMAIN_SEPARATOR;
    bytes32 public constant PERMIT_TYPEHASH = keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 amount);
    constructor(string memory _name,
        string memory _symbol,
        uint256 initialSupply,
        uint256 max_supply_val) {
        name = _name;
        owner = msg.sender;
        symbol = _symbol;
        totalSupply = initialSupply;
        maxSupply = max_supply_val;
        demcimals = 18;
        balanceOf[msg.sender] = totalSupply;
        uint256 chainId;
        assembly {
            chainId := chainid()
        }
        DOMAIN_SEPARATOR = keccak256(abi.encode(
            keccak256(
                "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
            ),
            keccak256(bytes(name)),
            bytes32("1"),
            chainId,
            address(this)
        ));

        emit Transfer(address(0), msg.sender, totalSupply);
    }
    modifier onlyOwner{
        require(msg.sender == owner,"not owner");
        _;
    }
    function transfer(address _to, uint256 _amount) external  returns (bool){
        require(_to != address(0), "Transfered to a wrong address") ;
        require(_amount > 0, "Transfered amount should be larger to equal to zero");
        require(_amount<=balanceOf[msg.sender], "Transfered amount is higher than the balance of this account");
        unchecked{
        balanceOf[msg.sender] = balanceOf[msg.sender] - _amount;
        balanceOf[_to] = balanceOf[_to] + _amount;}
        emit Transfer(msg.sender, _to, _amount);
        return true;
    }
    function burn(uint256 _amount) external {
        require(_amount > 0, "Burned amound should be larger or equal to 0");
        require(_amount<=balanceOf[msg.sender], "Burned amount should be fewer or equal to 0");
        unchecked{
        balanceOf[msg.sender] = balanceOf[msg.sender] - _amount;}
        totalSupply -= _amount;
        emit Transfer(msg.sender, address(0), _amount);

    }
    function mint(address _to, uint256 _amount) external onlyOwner {
        require(_to != address(0), "Can't be sent to address 0");
        require(_amount > 0, "Minted amound should be larger or equal to 0");
        require(totalSupply + _amount < maxSupply, "Exceed the max_supply_val");
        balanceOf[_to] += _amount;
        totalSupply += _amount;
        emit Transfer(address(0), _to, _amount);
    }
    function approve(address spender, uint amount) external returns(bool){
        require(spender != address(0), "Can't set the address to be address(0)");
        require(amount == 0 || allowance[msg.sender][spender] == 0, "To change the approve amount, you should first set the approve amount to 0");
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }
    function transferFrom(address from, address to, uint amount) external returns(bool){
        require(from != address(0),"Can't be sent from address(0)");
        require(to != address(0),"Can't be sent to address(0)");
        require(balanceOf[from] >= amount,"balance of starting address must be positive");
        require(allowance[from][msg.sender] >= amount ,"allowance amount must be higher than amount");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        allowance[from][msg.sender] -= amount;
        emit Transfer(from, to, amount);
        return true;
    }
    function increaseAllowance(address spender, uint256 addedValue) external returns (bool){
        require(spender != address(0), "spender can't be sent to address(0)");
        require(addedValue >= 0, "addedvalue should be larger or equal to 0");
        uint256 newAllowance = allowance[msg.sender][spender] + addedValue;
        allowance[msg.sender][spender] = newAllowance;
        emit Approval(msg.sender, spender, newAllowance);
        
        return true;
    }
    function decreaseAllowance(address spender, uint256 subtractedValue)external returns (bool){
        require(spender != address(0), "spender can't be sent to address(0)");
        require(subtractedValue >= 0, "subtractive value should be larger or equal to 0");
        if (subtractedValue > allowance[msg.sender][spender]) {
            revert();
        }
        allowance[msg.sender][spender] -= subtractedValue;
        emit Approval(msg.sender, spender, allowance[msg.sender][spender]);
        return true;
    }
    function permit(
    address owner_permit,
    address spender,
    uint256 value,
    uint256 deadline,
    uint8 v,
    bytes32 r,
    bytes32 s
    ) external {
        require(block.timestamp <= deadline);
        bytes32 structHash = keccak256(abi.encode(
            PERMIT_TYPEHASH,
            owner_permit,
            spender,
            value,
            nonces[owner_permit],
            deadline
        )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, structHash));
        address the_address = ecrecover(digest,v, r, s);
        require(the_address == owner_permit, "Invalid signature");
        nonces[owner_permit]++;
        allowance[owner_permit][spender] = value;
        emit Approval(owner_permit, spender, value);
    }   
}