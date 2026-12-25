# Astra Linux for WSL 2

[Русский](README.md) · **English** · [Releases](https://github.com/doefimov/astra-wsl-builder/releases) · [Builds and tests](https://github.com/doefimov/astra-wsl-builder/actions/workflows/astra.yml)

Run Astra Linux 1.7 or 1.8 in WSL 2 on x86-64 Windows. The builder uses [Astra Linux UBI images](https://registry.astralinux.ru/) and adds Bash, first-run account setup and `sudo` access.

## Install

1. Download **one** `.wsl` file from the [latest release](https://github.com/doefimov/astra-wsl-builder/releases/latest). For the older `v1.0.0` release, extract the ZIP first.
2. If the release includes `SHA256SUMS`, run `Get-FileHash .\filename.wsl` in PowerShell and compare the SHA-256 value with the entry for your file. Stop if they differ.
3. Open PowerShell in your download folder and run the command below using the filename you downloaded.

```powershell
wsl --install --from-file .\AstraSE18-1.8.7-amd64.wsl --version 2
```

Enter a username and a non-empty password on first launch. The prompts are in Russian. If WSL does not recognize `--from-file`, run `wsl --update`.

| Version | Example filename | Open again |
| --- | --- | --- |
| Astra Linux 1.7 | `AstraSE17-1.7.11-amd64.wsl` | `wsl -d AstraSE17` |
| Astra Linux 1.8 | `AstraSE18-1.8.7-amd64.wsl` | `wsl -d AstraSE18` |

You can install both versions side by side. Installing a new image leaves existing distributions unchanged.

## Build from source

Use GNU Make and Docker with Buildx, Linux/amd64 support and [COPY --exclude](https://docs.docker.com/reference/dockerfile/#copy---exclude). Run the command you need from the repository root.

```bash
make all                       # both versions from the Makefile
make build17 ASTRA17=1.7.11    # 1.7 only
make build18 ASTRA18=1.8.7     # 1.8 only
make clean                     # remove dist/
```

Local builds produce uncompressed files in `dist/`, for example `dist/AstraSE18-1.8.7.wsl`. Release builds use gzip compression and add `-amd64` to the filename. WSL opens both formats directly.

## Tests and releases

On the default branch, [GitHub Actions](.github/workflows/astra.yml) checks stable tags matching `1.7.N` and `1.8.N` against the latest release daily at 05:37 UTC. It skips `latest`, `uu` and `mg` variants. An update to either series triggers a build of both. The check fails on a downgrade.

The [Windows test](.github/test-wsl.ps1) installs both images in WSL 2 and checks account creation, sign-in after restart, Windows drive access, DNS and `sudo`. Each release includes those exact files, their checksums and a `BUILDINFO.txt` listing the commit, UBI digests and package versions.

- Tags use `wsl-YYYY.MM.DD.N`, with the UTC date and a daily revision number.
- Pushes to `ci/**` run checks without publishing. Set the repository variable `DISTRIBUTE_IMAGES=true` to transfer images to Windows and allow releases from `master`.
- A manual run on `master` with `publish` enabled can release a fix for unchanged Astra versions. Manual runs without this option only test the builds.
- Run `bash .github/test-versions.sh` to test version selection locally with Bash and jq.
