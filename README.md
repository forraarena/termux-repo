# renpy-suite Termux APT Repository

Install `renpy-suite` on Android (Termux `aarch64`):

```bash
curl -sL https://forraarena.github.io/termux-repo/setup.sh | bash
pkg install renpy-suite
```

Or add the repository manually:

```bash
echo "deb [trusted=yes] https://forraarena.github.io/termux-repo stable main" > "$PREFIX/etc/apt/sources.list.d/renpy-suite.list"
pkg update && pkg install renpy-suite
```
