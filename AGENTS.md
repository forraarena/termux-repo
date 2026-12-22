# Agent Guide: `forraarena/termux-repo`

This repository is a self-hosted **Termux APT repository** served via GitHub Pages (`https://forraarena.github.io/termux-repo/`), hosting prebuilt `aarch64` `.deb` packages for:
- **`renpy-suite`** (from `/Users/anubhavpuri/Documents/Antigravity/rs-r/renpy-suite`)
- **`ersh`** (from `/Users/anubhavpuri/Documents/Antigravity/ersh`)

---

## 1. Repository Layout

```text
termux-repo/
├── .gh/                          # GITIGNORED! Isolated `gh` CLI auth for `forraarena`
├── .gitignore                    # Ignores .gh/ and .DS_Store
├── AGENTS.md                     # This guide
├── README.md                     # User-facing install instructions
├── index.html                    # GitHub Pages landing page
├── setup.sh                      # One-liner Termux APT source installer
├── dists/
│   └── stable/
│       ├── Release               # APT Release file (MD5Sum, SHA1, SHA256)
│       └── main/
│           └── binary-aarch64/
│               ├── Packages      # APT package index
│               └── Packages.gz   # Gzipped APT package index
└── pool/
    └── main/
        ├── e/ersh/
        │   └── ersh_<ver>_aarch64.deb
        └── r/renpy-suite/
            └── renpy-suite_<ver>_aarch64.deb
```

---

## 2. GitHub Authentication & Account Isolation

This repo is owned by the **`forraarena`** GitHub account, which is **isolated** from the user's primary `gh` login (`~/.config/gh`).

- **Always** prefix `gh` commands for this repo with:
  ```zsh
  export GH_CONFIG_DIR=/Users/anubhavpuri/Documents/Antigravity/termux-repo/.gh
  ```
- **Never** run `gh auth login` or `gh auth switch` without `GH_CONFIG_DIR` set to `.gh/`, and **never** commit or remove `.gh/` from `.gitignore`.
- Local `.git/config` in this repo is preconfigured with:
  - `user.name = forraarena`
  - `user.email = forraarena@users.noreply.github.com`
  - `credential.helper = !GH_CONFIG_DIR=/Users/anubhavpuri/Documents/Antigravity/termux-repo/.gh gh auth git-credential`
- If `forraarena`'s token expires, re-authenticate with:
  ```zsh
  GH_CONFIG_DIR=/Users/anubhavpuri/Documents/Antigravity/termux-repo/.gh gh auth login -p https -w
  ```

---

## 3. Cross-Compiling Binaries for Termux (`aarch64-linux-android`)

Both `renpy-suite` and `ersh` are Rust workspaces targeting `aarch64-linux-android` (API 24+, matching Termux's minimum Android 7.0 requirement).

### Toolchain Environment (macOS + Android NDK)
```zsh
NDK=/Users/anubhavpuri/Library/Android/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/darwin-x86_64/bin
export CC_aarch64_linux_android="$NDK/aarch64-linux-android24-clang"
export AR_aarch64_linux_android="$NDK/llvm-ar"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$NDK/aarch64-linux-android24-clang"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_AR="$NDK/llvm-ar"
```

### Building `renpy-suite`
Set `RENPY_SUITE_EMBED_ABIS=arm64-v8a,armeabi-v7a` so the embedded `.rtpack` drops `x86_64` emulator libs and keeps the `.deb` around ~49 MB (well under GitHub's 100 MB per-file limit):
```zsh
cd /Users/anubhavpuri/Documents/Antigravity/rs-r/renpy-suite
RENPY_SUITE_EMBED_ABIS=arm64-v8a,armeabi-v7a cargo build --release --target aarch64-linux-android
# Output: target/aarch64-linux-android/release/renpy-suite (~52 MB, stripped via Cargo.toml)
```

### Building `ersh`
```zsh
cd /Users/anubhavpuri/Documents/Antigravity/ersh
cargo build --release --target aarch64-linux-android
"$NDK/llvm-strip" target/aarch64-linux-android/release/ersh
# Output: target/aarch64-linux-android/release/ersh (~6.3 MB)
```

---

## 4. Packaging `.deb` Files & Regenerating APT Metadata

macOS does not include `dpkg-deb` by default. Build `.deb` files using Python's standard library (`tarfile` with `USTAR_FORMAT`, `uid=0`, `gid=0` + standard `!<arch>\n` `ar` framing):

- **Termux install path inside `data.tar.gz`:**
  `./data/data/com.termux/files/usr/bin/<package_name>` (mode `0755`)
- **Required `control` fields inside `control.tar.gz`:**
  `Package`, `Version`, `Architecture: aarch64`, `Maintainer`, `Installed-Size` (KiB), `Homepage`, `Description` (and optional `Recommends`, e.g. `unrar, p7zip` for `renpy-suite`).
- **APT index files to regenerate whenever any `.deb` is added or updated:**
  1. `dists/stable/main/binary-aarch64/Packages` — one stanza per package with `Filename` (relative to repo root, e.g. `pool/main/r/renpy-suite/renpy-suite_0.1.0_aarch64.deb`), `Size`, `MD5sum`, `SHA1`, `SHA256`.
  2. `dists/stable/main/binary-aarch64/Packages.gz` — gzip-compressed copy of `Packages`.
  3. `dists/stable/Release` — `Origin`, `Label`, `Suite: stable`, `Codename: stable`, `Date`, `Architectures: aarch64`, `Components: main`, and `MD5Sum:` / `SHA1:` / `SHA256:` blocks listing `main/binary-aarch64/Packages` and `main/binary-aarch64/Packages.gz` with exact byte sizes and hashes.

> **Important:** Every update to `renpy-suite` or `ersh` **must** bump `Version:` (e.g. `0.1.1`) or Termux `pkg upgrade` will not detect a newer version.

---

## 5. Pushing to GitHub & Verifying GitHub Pages

### Avoiding `HTTP 408` on Large `.deb` Pushes
When pushing ~50 MB `.deb` files over HTTPS, **do not** set a huge `http.postBuffer` (e.g. `500M`), which can buffer the pack and trigger `RPC failed; HTTP 408` on slower uplinks. Keep `http.postBuffer` small (2 MB) over default HTTP/2 so `git` streams chunks cleanly:
```zsh
cd /Users/anubhavpuri/Documents/Antigravity/termux-repo
export GH_CONFIG_DIR=/Users/anubhavpuri/Documents/Antigravity/termux-repo/.gh
git config http.postBuffer 2097152
git add README.md index.html setup.sh dists pool
git commit -m "Release <pkg> <version> aarch64"
git push origin main
```

### Verifying Deployment
GitHub Pages builds from `main` (`/`) asynchronously after `git push`. Wait until `status` is `"built"` and verify `HTTP/2 200`:
```zsh
GH_CONFIG_DIR=/Users/anubhavpuri/Documents/Antigravity/termux-repo/.gh \
  gh api repos/forraarena/termux-repo/pages/builds/latest --jq '{status, commit, error}'

curl -sI "https://forraarena.github.io/termux-repo/dists/stable/Release" | head -n 3
curl -sI "https://forraarena.github.io/termux-repo/dists/stable/main/binary-aarch64/Packages.gz" | head -n 3
curl -sI "https://forraarena.github.io/termux-repo/pool/main/<first_letter>/<pkg>/<pkg>_<ver>_aarch64.deb" | head -n 3
```

---

## 6. Using & Troubleshooting in Termux

### First-Time Setup on Termux (`aarch64`)
```bash
curl -sL https://forraarena.github.io/termux-repo/setup.sh | bash
pkg install renpy-suite ersh
```

What `setup.sh` does:
- Writes `deb [trusted=yes] https://forraarena.github.io/termux-repo stable main` to `$PREFIX/etc/apt/sources.list.d/renpy-suite.list`.
- Runs `pkg update -y`.

### Upgrading Packages Later
```bash
pkg update && pkg upgrade
```

### Common Issues
- **`Unable to locate package ...`:** Check `uname -m` in Termux (must be `aarch64`), verify `$PREFIX/etc/apt/sources.list.d/renpy-suite.list` exists, and run `pkg update`.
- **`404 Not Found` on `.deb` right after push:** GitHub Pages build is still in progress (`"status": "building"`). Wait ~20–30s for `"status": "built"`, then run `pkg update` again.
- **Size mismatch / Hash sum mismatch:** `Packages` or `Release` was not regenerated after replacing a `.deb`. Regenerate `Packages`, `Packages.gz`, and `Release` together in the same commit.
