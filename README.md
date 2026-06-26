# RISC-V Morse Code Translator

A real-time Morse code translator written in **RISC-V assembly**, running on an FPGA-based **RV32IM microcontroller system**.

The system lets a user type a message using a keypad, displays it on an LCD, and converts the message into Morse code played through a **custom Verilog buzzer peripheral**. Morse playback is handled using **timer interrupts and a finite state machine**, allowing the CPU to stay responsive while sound is playing.

---

## 🎮 Demo

<p align="center">
  <a href="https://youtube.com/shorts/3gPNO_QHQqA?si=Px3F1SYFwOdbTV9c">
    <img src="assets/mc.png" alt="Watch the demo on YouTube" width="700">
  </a>
</p>

<p align="center">
  <b>▶ Click the image to watch the demo</b>
</p>

---
## Project Highlights

- Built a complete embedded application in **RISC-V assembly**
- Used **machine mode** and **user mode** separation
- Implemented `ecall`-based system calls for controlled hardware access
- Wrote a **trap handler** for system calls, exceptions, and interrupts
- Used **timer interrupts** to drive non-blocking Morse playback
- Designed a **finite state machine** for dot, dash, symbol gap, and character gap timing
- Implemented keyboard scanning and **debouncing**
- Controlled an LCD through **memory-mapped I/O**
- Used a circular queue to buffer Morse messages
- Added a **custom memory-mapped buzzer peripheral** in Verilog
- Verified the buzzer hardware using a Verilog testbench

---

## How It Works

The user types a message on the keypad. Each character is shown on the LCD as it is entered.

When `SW1` is pressed, the current message is translated into Morse code and added to a circular playback queue. The LCD is then cleared so the user can immediately start typing another message.

Morse playback runs in the background. Instead of blocking the CPU with delay loops, a hardware timer periodically interrupts the processor. Each interrupt advances the Morse playback finite state machine by one step.

This means the system can continue scanning the keyboard and accepting new input while a previous message is still being played.

---

## System Architecture

```text
+----------------------+
| User Application     |
|----------------------|
| Keypad input         |
| LCD message display  |
| SW1 submit handling  |
+----------+-----------+
           |
           | ecall
           v
+----------------------+
| Machine Mode Layer   |
|----------------------|
| Trap handler         |
| System call dispatch |
| Timer ISR            |
| Peripheral routines  |
+----------+-----------+
           |
           | memory-mapped I/O
           v
+----------------------+
| Hardware Peripherals |
|----------------------|
| LCD                  |
| Keypad               |
| Timer                |
| Interrupt controller |
| Custom buzzer        |
+----------------------+
```

---

## Interrupt-Driven Morse Playback

The Morse player is implemented as a timer-driven finite state machine.

The FSM handles:

- Loading the next Morse character from the queue
- Turning the buzzer on for dots and dashes
- Waiting between symbols
- Waiting between characters
- Returning to idle when the queue is empty

Each Morse character is stored as a word, where each byte represents one symbol:

```text
0 = end / unused
1 = dot
2 = dash
```

Example:

```text
A = .-   = [1, 2, 0, 0]
B = -... = [2, 1, 1, 1]
```

This representation keeps playback simple because the FSM can load one word and step through each byte using an index.

---

## Custom Buzzer Peripheral

I extended the FPGA user peripheral area with a custom buzzer controller written in Verilog.

The processor controls the buzzer through a memory-mapped register. Bit `0` of the written value acts as an enable signal.

When enabled:

1. A hardware counter runs from the system clock
2. Every 10,000 clock cycles, the counter resets
3. The buzzer output toggles
4. This produces a square wave
5. The square wave drives the buzzer pin

I verified the peripheral with a Verilog testbench before running it on the physical board. The testbench checked reset behaviour, enable/disable writes, counter operation, and output toggling.

---

## Embedded Systems Concepts Demonstrated

This project brings together the main low-level concepts from the microcontrollers course:

### RISC-V Assembly

- Register-level programming
- Stack usage
- Procedure calls
- Calling conventions
- Byte and word manipulation
- Modular assembly libraries

### Privilege and System Calls

- Machine mode and user mode separation
- `ecall` instructions
- Trap handling
- System call dispatch
- Controlled access to privileged hardware

### Interrupts and Real-Time Behaviour

- Timer configuration
- Interrupt service routines
- Non-blocking background playback
- Event-driven program structure

### Hardware Interfacing

- Memory-mapped I/O
- LCD control
- Keyboard scanning
- Button/switch input
- Debouncing
- Custom Verilog peripheral design

---

## Repository Structure

```text
.
├── application.s              # Main user application
├── startup.s                  # Startup and initialisation code
├── trap_handler.s             # Trap, syscall, and interrupt handling
├── system_information.s       # System constants and memory-mapped addresses
├── print_library.s            # LCD printing routines
├── print_character.s          # Character output support
├── keyboard_library.s         # Keyboard scanning and debouncing
├── button_library.s           # Switch/button handling
└── morse_code_library.s       # Morse translation, queue, and playback FSM
```

---

## Supported Input

The keypad used in the lab supports a limited character set, so Morse playback is implemented for `A` to `F`.

Numbers can still be typed and displayed on the LCD, but they are ignored by the Morse translator.

---

## What I Learned

This project gave me practical experience with the hardware/software boundary in embedded systems.

The most important design decision was making Morse playback non-blocking. A simpler version could have used delay loops, but that would stop the CPU from doing anything else while the buzzer played. By using timer interrupts and an FSM, the system remains responsive and can continue accepting input.

I also gained experience building a small operating-system-like layer in RISC-V assembly, using traps, system calls, interrupt routines, privilege separation, and memory-mapped peripheral access.

Finally, designing the buzzer peripheral in Verilog helped connect the software side of embedded programming with hardware design and FPGA-based system extension.

---

## Tech Stack

- RISC-V assembly
- RV32IM processor
- FPGA-based microcontroller system
- Verilog
- Memory-mapped I/O
- Timer interrupts
- LCD, keypad, switches, and buzzer peripherals