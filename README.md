### Anonymous Team Voting — FHE Homomorphic Tally

This project establishes a simple, secure, and confidential on-chain voting mechanism built on the Zama FHEVM. Its core purpose is to facilitate an **Anonymous Team Award (MVP)** selection, where participants vote for the most valuable contributor **without the risk of social pressure or coercion**, as all votes are submitted and tallied under full encryption.

Voters submit their encrypted candidate ID, and the smart contract **homomorphically tallies** the votes without ever decrypting the intermediate or final results.

> **Stack**: Solidity ^0.8.25 · Zama FHEVM `@fhevm/solidity/lib/FHE.sol` · Relayer SDK `@zama-fhe/relayer-sdk` · Network: Sepolia
>
> **Deployed Contract Address:** `0xae88d177f4C3E7141Ac770eC36133C854c298c54`

### Highlights

- **Encrypted Votes** — Voters submit the index of their preferred candidate (0 to N-1) as an **`externalEuint8`** ciphertext.
- **Homomorphic Tallying** — The contract aggregates votes using **`FHE.eq`** (equality check) and **`FHE.add`** (addition) to maintain a running encrypted sum (`euint32`) for each candidate.
- **Vote Privacy** — The tally remains encrypted on-chain at all times. Neither the contract nor the public can see individual votes or the final count, eliminating pressure.
- **Fine-Grained Access Control (ACL)** — Only the contract owner can publicly reveal the final count (`makeSumPublic`) or grant decryption access to specific addresses (`grantSumAccess`) using the `FHE.allow` mechanism.
- **Fixed Candidates** — The number of candidates is set immutably upon deployment.

### Prerequisites

- **Node.js**: Version 20 or higher
- **npm or yarn/pnpm**: Package manager

### Installation

1. **Install dependencies**

   ```bash
   npm install
   ```

2. **Set up environment variables**

   ```bash
   npx hardhat vars set MNEMONIC

   # Set your Infura API key for network access
   npx hardhat vars set INFURA_API_KEY
   ``````

3. **Deploy to local network**

   ```bash
   # Start a local FHEVM-ready node
   npx hardhat node
   # Deploy to local network
   npx hardhat deploy --network localhost
   ```

4. **Deploy to Sepolia Testnet**

   ```bash
   # Deploy to Sepolia
   npx hardhat deploy --network sepolia
   # Verify contract on Etherscan
   npx hardhat verify --network sepolia <CONTRACT_ADDRESS>

5. **Cleanup and Re-deployment** 

Use these commands to perform a clean deployment by removing old artifacts and cache before compiling and deploying to Sepolia.
```bash
# 1. Clean the project (removes cache and artifacts)
npx hardhat clean
# 2. Alternative/Manual cleaning (if hardhat clean fails)
rm -rf deployments
rm -rf artifacts cache
# 3. Compile the contract
npx hardhat compile
# 4. Deploy to Sepolia (after cleaning and compiling)
npx hardhat deploy --network sepolia
