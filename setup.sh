#!/bin/bash

echo "Setting up ZK Bridge project..."

# Install dependencies
npm install

# Install circom
echo "Installing circom..."
curl --proto '=https' --tlsv1.2 https://sh.rustup.rs -sSf | sh
source ~/.cargo/env
git clone https://github.com/iden3/circom.git
cd circom
cargo build --release
cargo install --path circom
cd ..

# Compile circuits
echo "Compiling circuits..."
npm run compile:circuits

# Setup trusted setup
echo "Setting up trusted setup..."
npm run setup:ptau
npm run setup:ceremony
npm run setup:final
npm run setup:zkey
npm run setup:vkey

# Generate Solidity verifier
snarkjs zkey export solidityverifier circuits/bridge_0000.zkey contracts/fuji/verifier.sol

echo "Setup completed!"
echo "Next steps:"
echo "1. Copy .env.example to .env and fill in your values"
echo "2. Deploy contracts: npm run deploy:sepolia && npm run deploy:fuji"
echo "3. Start the prover: npm run start:prover"