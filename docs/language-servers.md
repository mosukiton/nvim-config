# Language servers

This config doesn't install language servers. Neovim starts the ones it finds on your `PATH` and shows one warning listing any that are missing. Install each server with a tool that checks what it downloads, at the version recorded in `lua/mosukiton/pins.lua`, then run `:checkhealth mosukiton` to confirm.

| Server | Executable | Version | Linux | Windows |
| --- | --- | --- | --- | --- |
| `lua_ls` | `lua-language-server` | 3.19.2 | Release tarball, checked against the SHA-256 below | Scoop |
| `basedpyright` | `basedpyright-langserver` | 1.40.2 | uv (PyPI) | uv (PyPI) |
| `clangd` | `clangd` | Whatever your package manager ships | apt / dnf / pacman | Scoop (`llvm`) |
| `roslyn` | `roslyn-language-server` | 5.13.0-1.26514.10 | .NET global tool | .NET global tool |

Neovim must be started from a shell whose `PATH` includes these executables. Mason used to add its own `bin` folder to `PATH` inside Neovim; nothing does that now.

## lua-language-server 3.19.2

**Linux (x86-64).** Download the release, check it against the recorded hash, and install it under `~/.local`:

```bash
cd "$(mktemp -d)"
curl -fLO https://github.com/LuaLS/lua-language-server/releases/download/3.19.2/lua-language-server-3.19.2-linux-x64.tar.gz
echo "93ad326b10f6c00911dd8c450fa098332dbd8f9f45d1052f5636a2d54479b947  lua-language-server-3.19.2-linux-x64.tar.gz" | sha256sum --check
mkdir -p ~/.local/share/lua-language-server-3.19.2 ~/.local/bin
tar -xzf lua-language-server-3.19.2-linux-x64.tar.gz -C ~/.local/share/lua-language-server-3.19.2
cat > ~/.local/bin/lua-language-server <<'EOF'
#!/bin/sh
exec "$HOME/.local/share/lua-language-server-3.19.2/bin/lua-language-server" "$@"
EOF
chmod +x ~/.local/bin/lua-language-server
```

If `sha256sum --check` doesn't print `OK`, stop: the file isn't the one that was reviewed. The wrapper script keeps the server's files together in one folder, which is why a plain symlink isn't used.

On Arch you can use `sudo pacman -S lua-language-server` instead. Arch's version may differ, so set `lua_ls`'s `version` in `pins.lua` to what it installs.

**Windows.**

```powershell
scoop install lua-language-server
scoop hold lua-language-server
```

Scoop checks the download against the SHA-256 in its manifest. For 3.19.2 that's `4a3dc851b3b31e7b75a23f645d1ba4a2137579a55f5fa4edbb17a3e2a6254044`, the same value computed from the GitHub release. `scoop hold` stops `scoop update *` from upgrading it. If Scoop already offers a newer version, follow [Upgrading a server](#upgrading-a-server) instead of installing an old one.

These hashes were computed from the GitHub release on 2026-12-01. The Windows value matches the one Scoop's maintainers recorded independently.

## basedpyright 1.40.2

The same on Linux and Windows, using [uv](https://docs.astral.sh/uv/):

```bash
uv tool install basedpyright==1.40.2 --with nodejs-wheel-binaries==24.19.0
```

basedpyright runs on a Node.js build that comes from the `nodejs-wheel-binaries` package. basedpyright only asks for `>=20.13.1`, so `--with` pins Node.js too. PyPI never lets a published file be replaced, so a pinned version always means the same file.

uv puts the executables in `~/.local/bin` (Windows: `%USERPROFILE%\.local\bin`). Run `uv tool update-shell` once if that folder isn't on your `PATH`. With pipx instead: `pipx install basedpyright==1.40.2`, then `pipx inject basedpyright nodejs-wheel-binaries==24.19.0`.

## clangd

Install it from your OS package manager, which checks package signatures (Linux) or manifest hashes (Scoop). The version is whatever that manager ships, so `pins.lua` records `version = nil` for clangd and the health check only reports what it finds.

| System | Command |
| --- | --- |
| Debian / Ubuntu | `sudo apt install clangd` |
| Fedora | `sudo dnf install clang-tools-extra` |
| Arch | `sudo pacman -S clang` |
| Windows | `scoop install llvm` (adds LLVM's `bin`, including `clangd.exe`, to `PATH`) |

## roslyn-language-server 5.13.0-1.26514.10

```bash
dotnet tool install --global roslyn-language-server --version 5.13.0-1.26514.10
```

Already installed? Use `dotnet tool update` with the same arguments. The .NET global tools folder (`~/.dotnet/tools`, Windows: `%USERPROFILE%\.dotnet\tools`) must be on `PATH`.

## Removing what Mason installed

Delete Mason's folder so its old binaries can't be picked up:

```bash
rm -rf ~/.local/share/nvim/mason
```

```powershell
Remove-Item -Recurse -Force "$env:LOCALAPPDATA\nvim-data\mason"
```

Then run `:Lazy clean` in Neovim to delete the `mason.nvim`, `mason-lspconfig.nvim` and `mason-tool-installer.nvim` plugin folders.

## Upgrading a server

1. Read the release notes for the new version.
2. Install it as above. For lua-language-server, download the new archive, compute its hash with `sha256sum` (Windows: `Get-FileHash`), and compare it with a second source such as Scoop's manifest before trusting it.
3. Update the version in `lua/mosukiton/pins.lua` and the commands and hashes in this file, and commit both.
4. Restart Neovim and run `:checkhealth mosukiton`.

## Adding a server

1. Add it to `servers` in `lua/mosukiton/lsp/init.lua`.
2. Add it to `language_servers` in `lua/mosukiton/pins.lua`, with the command that prints its version.
3. Document how to install it here.
