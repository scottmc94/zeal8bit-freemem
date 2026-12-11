# freemem for Zeal 8-bit OS

A Z80 assembly command-line utility for [Zeal 8-bit OS](https://github.com) that reports total, used, and free physical RAM, as well as the 24-bit physical addresses of unallocated 16 KB MMU pages.

*Built collaboratively by Scott and Gemini (Google AI).*

<img width="464" height="412" alt="freemem" src="https://github.com/user-attachments/assets/bd0fb369-3819-4588-a8f6-d8725f5c05a3" />

## Usage

```text
freemem.bin [-v] [-h|--help]
```

* *(no flags)* — Displays Total, Used, and Free RAM in KB and 16 KB pages.
* `-v` — Lists the 24-bit physical address of every free 16 KB page.
* `-h`, `--help` — Displays help information.

## Building with [ZDE](https://github.com/zoul0813/zeal-dev-environment) / CMake

```bash
zde cmake
```

## Documentation

* [Line-by-Line Z80 Assembly Guide](doc/freemem_z80_line_by_line_guide.pdf)
* [Hex Memory Maps & CPU Register State Diagrams](doc/freemem_hex_and_register_diagrams.pdf)
