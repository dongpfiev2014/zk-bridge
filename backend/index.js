const { ethers } = require('ethers');
const snarkjs = require('snarkjs');
const fs = require('fs');
require('dotenv').config();

class ZKBridgeProver {
    constructor() {
        this.sepoliaProvider = new ethers.JsonRpcProvider(process.env.SEPOLIA_RPC_URL);
        this.fujiProvider = new ethers.JsonRpcProvider(process.env.FUJI_RPC_URL);
        this.wallet = new ethers.Wallet(process.env.PRIVATE_KEY);
        this.sepoliaWallet = this.wallet.connect(this.sepoliaProvider);
        this.fujiWallet = this.wallet.connect(this.fujiProvider);
        
        this.lockContract = new ethers.Contract(
            process.env.SEPOLIA_LOCK_CONTRACT,
            require('../artifacts/contracts/sepolia/TokenLock.sol/TokenLock.json').abi,
            this.sepoliaProvider
        );
        
        this.verifierContract = new ethers.Contract(
            process.env.FUJI_VERIFIER_CONTRACT,
            require('../artifacts/contracts/fuji/BridgeVerifier.sol/BridgeVerifier.json').abi,
            this.fujiWallet
        );
    }
    
    async start() {
        console.log('Starting ZK Bridge Prover...');
        
        // Listen for TokensLocked events
        this.lockContract.on('TokensLocked', async (user, amount, lockId, timestamp, event) => {
            console.log(`New lock detected: ${user}, ${amount.toString()}, ${lockId}`);
            
            try {
                await this.processLockEvent({
                    user,
                    amount: amount.toString(),
                    lockId,
                    timestamp: timestamp.toString(),
                    blockNumber: event.blockNumber
                });
            } catch (error) {
                console.error('Error processing lock event:', error);
            }
        });
        
        console.log('Prover started successfully');
    }
    
    async processLockEvent(lockData) {
        console.log('Processing lock event:', lockData);
        
        // Generate proof
        const proof = await this.generateProof(lockData);
        
        // Submit proof to Fuji
        await this.submitProof(proof, lockData);
    }
    
    async generateProof(lockData) {
        console.log('Generating ZK proof...');
        
        const input = {
            lockId: lockData.lockId,
            amount: lockData.amount,
            userAddress: lockData.user,
            blockNumber: lockData.blockNumber,
            nonce: Math.floor(Math.random() * 1000000) // Random nonce
        };
        
        const { proof, publicSignals } = await snarkjs.groth16.fullProve(
            input,
            'circuits/bridge.wasm',
            'circuits/bridge_0000.zkey'
        );
        
        console.log('Proof generated successfully');
        return { proof, publicSignals };
    }
    
    async submitProof(zkProof, lockData) {
        console.log('Submitting proof to Fuji...');
        
        const { proof, publicSignals } = zkProof;
        
        // Format proof for Solidity
        const solidityProof = {
            a: [proof.pi_a[0], proof.pi_a[1]],
            b: [[proof.pi_b[0][1], proof.pi_b[0][0]], [proof.pi_b[1][1], proof.pi_b[1][0]]],
            c: [proof.pi_c[0], proof.pi_c[1]]
        };
        
        try {
            const tx = await this.verifierContract.verifyAndMint(
                solidityProof.a,
                solidityProof.b,
                solidityProof.c,
                publicSignals
            );
            
            console.log('Proof submitted, tx hash:', tx.hash);
            await tx.wait();
            console.log('Proof verified and tokens minted successfully');
        } catch (error) {
            console.error('Error submitting proof:', error);
        }
    }
}

// Start the prover
if (require.main === module) {
    const prover = new ZKBridgeProver();
    prover.start().catch(console.error);
}

module.exports = ZKBridgeProver;