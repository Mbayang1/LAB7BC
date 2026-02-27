// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

contract Election {

    address public owner;
    uint public electionId;

    constructor() {
        owner = msg.sender;
    }

    // ================= STRUCTS =================

    struct Candidate {
        uint id;
        string name;
        uint voteCount;
    }

    struct ElectionData {
        uint startTime;
        uint endTime;
        bool active;
        uint winnerId;
    }

    // ================= STORAGE =================

    mapping(uint => ElectionData) public elections;
    mapping(uint => mapping(uint => Candidate)) public candidates;
    mapping(uint => uint) public candidateCount;
    mapping(uint => mapping(address => bool)) public hasVoted;

    // ================= EVENTS =================

    event ElectionStarted(uint electionId, uint startTime, uint endTime);
    event CandidateAdded(uint electionId, uint candidateId, string name);
    event VoteCast(uint electionId, uint candidateId, address voter);
    event ElectionEnded(uint electionId, uint winnerId);

    // ================= MODIFIERS =================

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier onlyDuringElection(uint _electionId) {
        require(elections[_electionId].active, "Election not active");
        require(block.timestamp >= elections[_electionId].startTime, "Not started");
        require(block.timestamp <= elections[_electionId].endTime, "Already ended");
        _;
    }

    // ================= FUNCTIONS =================

    function startElection(uint _durationInSeconds) public onlyOwner {

        // If previous election exists, ensure it's ended
        if (electionId > 0) {
            require(!elections[electionId].active, "Previous election still active");
        }

        electionId++;

        elections[electionId] = ElectionData({
            startTime: block.timestamp,
            endTime: block.timestamp + _durationInSeconds,
            active: true,
            winnerId: 0
        });

        emit ElectionStarted(electionId, block.timestamp, block.timestamp + _durationInSeconds);
    }

    function addCandidate(string memory _name) public onlyOwner {
        require(elections[electionId].active, "No active election");

        candidateCount[electionId]++;
        uint candidateId = candidateCount[electionId];

        candidates[electionId][candidateId] = Candidate({
            id: candidateId,
            name: _name,
            voteCount: 0
        });

        emit CandidateAdded(electionId, candidateId, _name);
    }

    function vote(uint _candidateId) public onlyDuringElection(electionId) {

        require(!hasVoted[electionId][msg.sender], "Already voted");
        require(_candidateId > 0 && _candidateId <= candidateCount[electionId], "Invalid candidate");

        candidates[electionId][_candidateId].voteCount++;
        hasVoted[electionId][msg.sender] = true;

        emit VoteCast(electionId, _candidateId, msg.sender);
    }

    function endElection() public onlyOwner {

        require(elections[electionId].active, "No active election");
        require(block.timestamp > elections[electionId].endTime, "Election still running");

        uint winningVoteCount = 0;
        uint winningId = 0;

        for (uint i = 1; i <= candidateCount[electionId]; i++) {
            if (candidates[electionId][i].voteCount > winningVoteCount) {
                winningVoteCount = candidates[electionId][i].voteCount;
                winningId = i;
            }
        }

        elections[electionId].winnerId = winningId;
        elections[electionId].active = false;

        emit ElectionEnded(electionId, winningId);
    }

    function getElectionResults(uint _electionId) 
        public 
        view 
        returns (string memory winnerName, uint voteCount)
    {
        require(!elections[_electionId].active, "Election still active");

        uint winnerId = elections[_electionId].winnerId;
        Candidate memory winner = candidates[_electionId][winnerId];

        return (winner.name, winner.voteCount);
    }
}