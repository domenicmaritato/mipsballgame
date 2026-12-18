# MIPS Ball Game

A Breakout-style arcade game developed entirely in MIPS assembly language. The player controls a paddle to bounce a ball, destroy blocks, and prevent the ball from falling off the screen.

## Gameplay Demo

[Watch Gameplay Video](https://github.com/domenicmaritato/mipsballgame/issues/1)

## Features

- Real-time ball movement and paddle controls
- Collision detection between the ball, paddle, walls, and blocks
- Sprite and tilemap-based graphics
- Level layouts and in-game HUD
- Game-over detection
- Modular assembly code for graphics, game logic, and level data

## Technologies

- MIPS Assembly
- MARS MIPS Simulator (modified University of Pittsburgh version)
- Memory-mapped I/O
- Framebuffer graphics

## How to Run

1. Clone this repository.
2. Download modified mars here: https://cs0447.gitlab.io/fa2026/resources/
3. Open `dmm279_proj1.asm`.
4. Assemble the program.
5. Open the Keypad and LED Display Simulator under Tools.
6. Connect the display to MIPS.
7. Run the program.

## Project Purpose

This project explores low-level programming through game development, including register management, memory manipulation, collision detection, graphics rendering, and real-time game logic.
