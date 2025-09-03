pragma circom 2.0.0;

include "circomlib/circuits/poseidon.circom";
include "circomlib/circuits/comparators.circom";

template BridgeProof() {
    // Public inputs
    signal input lockId;           // Lock transaction ID
    signal input amount;           // Amount locked
    signal input userAddress;      // User address
    signal input blockNumber;      // Block number of lock
    
    // Private inputs
    signal private input nonce;    // Random nonce for privacy
    
    // Output
    signal output commitment;
    
    // Components
    component hasher = Poseidon(5);
    component amountCheck = GreaterThan(64);
    
    // Constraints
    // 1. Amount must be greater than 0
    amountCheck.in[0] <== amount;
    amountCheck.in[1] <== 0;
    amountCheck.out === 1;
    
    // 2. Generate commitment hash
    hasher.inputs[0] <== lockId;
    hasher.inputs[1] <== amount;
    hasher.inputs[2] <== userAddress;
    hasher.inputs[3] <== blockNumber;
    hasher.inputs[4] <== nonce;
    
    commitment <== hasher.out;
}

component main = BridgeProof();