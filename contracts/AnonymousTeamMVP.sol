// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

/*
  AnonymousMVP — anonymous voting for a single context using Zama FHE
  - Voting is always open.
  - Members submit an encrypted candidate id (externalEuint8) + attestation.
  - Contract homomorphically tallies counts per candidate (euint32 sums).
  - Owner can make sums publicly decryptable or grant decryption access.
*/

import {
    FHE,
    ebool,
    euint8,
    euint32,
    externalEuint8
} from "@fhevm/solidity/lib/FHE.sol";

import { ZamaEthereumConfig } from "@fhevm/solidity/config/ZamaConfig.sol";

contract AnonymousTeamMVP is ZamaEthereumConfig {
    using FHE for *;

    // --- Core State ---

    address public owner;

    uint8 public candidateCount;

    // candidateIndex => encrypted sum (euint32)
    mapping(uint8 => euint32) private _sum;

    // (events)
    event VotingInitialized(address indexed contractOwner, uint8 initialCandidateCount);
    event VoteSubmitted(address indexed from, bytes32 voteHandle);
    event SumMadePublic(uint8 indexed candidateIndex);
    event SumAccessGranted(uint8 indexed candidateIndex, address indexed to);


    /// @notice Initializes the single anonymous voting context.
    /// @param initialCandidateCount The fixed number of candidates (N).
    constructor(uint8 initialCandidateCount) {
        require(initialCandidateCount > 0 && initialCandidateCount <= 255, "Invalid candidate count (1-255)");

        owner = msg.sender;
        candidateCount = initialCandidateCount;

        for (uint8 i = 0; i < candidateCount; ++i) {
            _sum[i] = FHE.asEuint32(0);

            FHE.allowThis(_sum[i]);
            FHE.allow(_sum[i], owner);

            if (i == type(uint8).max) break;
        }

        emit VotingInitialized(owner, candidateCount);
    }

    /**
     * @notice Submit an encrypted vote for a candidate.
     * @param encCandidate - external handle containing encrypted candidate id (uint8)
     * @param attestation - coprocessors' attestation for the external value
     */
    function submitVote(
        externalEuint8 encCandidate,
        bytes calldata attestation
    ) external returns (bytes32) {

        // 1) import external ciphertext
        euint8 v = FHE.fromExternal(encCandidate, attestation);

        require(FHE.isSenderAllowed(v), "sender not allowed for external handle");

        // 2) homomorphic summation
        uint8 n = candidateCount;
        for (uint8 i = 0; i < n; ++i) {
            // equality: eq := (v == i)
            ebool eq = FHE.eq(v, FHE.asEuint8(i));

            // convert eq -> addend (1 if equal else 0)
            euint32 oneIf = FHE.select(eq, FHE.asEuint32(1), FHE.asEuint32(0));

            // homomorphic addition: sum += oneIf
            _sum[i] = FHE.add(_sum[i], oneIf);

            FHE.allowThis(_sum[i]);
            FHE.allow(_sum[i], owner);
            FHE.allow(_sum[i], msg.sender);

            if (i == type(uint8).max) break;
        }

        bytes32 voteHandle = FHE.toBytes32(v);
        emit VoteSubmitted(msg.sender, voteHandle);
        return voteHandle;
    }

    // --- Results / access control ---

    /// @notice Return the ciphertext handle (bytes32) for candidate's encrypted sum
    function sumHandle(uint8 candidateIndex) external view returns (bytes32) {
        require(candidateIndex < candidateCount, "bad candidate");
        return FHE.toBytes32(_sum[candidateIndex]);
    }

    /// @notice Owner can make a candidate sum publicly decryptable
    function makeSumPublic(uint8 candidateIndex) external {
        require(msg.sender == owner, "not owner");
        require(candidateIndex < candidateCount, "bad candidate");

        FHE.makePubliclyDecryptable(_sum[candidateIndex]);
        emit SumMadePublic(candidateIndex);
    }

    /// @notice Owner can grant a specific address access to decrypt a candidate sum
    function grantSumAccess(uint8 candidateIndex, address to) external {
        require(msg.sender == owner, "not owner");
        require(to != address(0), "bad addr");
        require(candidateIndex < candidateCount, "bad candidate");

        FHE.allow(_sum[candidateIndex], to);
        emit SumAccessGranted(candidateIndex, to);
    }
}
