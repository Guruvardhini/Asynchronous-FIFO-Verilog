# Asynchronous FIFO Design and Verification

## Project Overview
Designed and verified an Asynchronous FIFO (First-In First-Out) using Verilog HDL and SystemVerilog. The project focuses on reliable data transfer between two independent clock domains using Clock Domain Crossing (CDC) techniques.

## Objectives
- Design an Asynchronous FIFO architecture.
- Implement data transfer between independent write and read clock domains.
- Understand binary and Gray code pointer operations.
- Implement pointer synchronization to handle clock domain crossing.
- Verify FIFO operations using a SystemVerilog testbench.

## Key Features
- Independent write and read clock domains.
- Binary-to-Gray and Gray-to-Binary conversion.
- Multi-stage pointer synchronization.
- FIFO Full and Empty detection.
- Layered SystemVerilog testbench.
- Scoreboard-based data checking.

## Project Modules
- Synchronizer
- Gray Code Converter
- Gray-to-Binary Converter
- Asynchronous FIFO Core

## Verification
The design was verified using a SystemVerilog testbench covering:
- Reset operation
- Write operation
- Read operation
- Full and Empty conditions
- Simultaneous read and write operations

## Tools Used
- Verilog HDL
- SystemVerilog
- Xilinx Vivado
- QuestaSim / ModelSim

## Project Structure
- `RTL/` – RTL design source code
- `Testbench/` – SystemVerilog verification code
- `Simulation/` – Simulation waveform file
- `run.do` – Simulation command script
- `Asynchronous_FIFO_Design_Documentation.docx` – Project documentation

## Project Status
RTL design and functional verification completed as part of VLSI design practice.
