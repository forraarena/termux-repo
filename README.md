# forraarena Termux APT Repository

Packages available for Android (Termux `aarch64`):
- `renpy-suite` (`0.2.0`) — TUI & CLI toolkit for porting, OBB-decoupling, patching, and redirecting Ren'Py Android games
- `ersh` (`0.1.0`) — Eksekrel Shell: pure-Rust interactive and scripting shell with fish-like UX and Bash compatibility

## Setup & Install

```bash
curl -sL https://forraarena.github.io/termux-repo/setup.sh | bash
pkg install renpy-suite ersh
```

Or add the repository manually:

```bash
echo "deb [trusted=yes] https://forraarena.github.io/termux-repo stable main" > "$PREFIX/etc/apt/sources.list.d/renpy-suite.list"
pkg update && pkg install renpy-suite ersh
```
