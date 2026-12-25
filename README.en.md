# Astra Linux for WSL 2

[Русский](README.md) · **English**

Build Astra Linux 1.7 and 1.8 images for WSL 2 on x86-64 Windows.
This independent project uses [Astra Linux UBI base images](https://registry.astralinux.ru/) and sets up a user account with Bash and `sudo` on first launch.

## Quick start

Building requires Docker with Linux/amd64 container support and GNU Make. Installation requires a version of WSL that supports `--from-file`. Run `wsl --update` if needed.

From the repository root, build the version you want. This example uses Astra Linux 1.8.7.

```bash
make build18 ASTRA18=1.8.7
```

On Windows, run the following command in PowerShell.

```powershell
wsl --install --from-file .\dist\AstraSE18-1.8.7.wsl --version 2
```

On first launch, enter a username and password. The prompts are in Russian. The account gets UID 1000 and access to `sudo`. Run `wsl -d AstraSE18` to open the distribution again.

| Series | Build command | File in `dist/` | WSL name |
| --- | --- | --- | --- |
| 1.7 | `make build17 ASTRA17=1.7.11` | `AstraSE17-1.7.11.wsl` | `AstraSE17` |
| 1.8 | `make build18 ASTRA18=1.8.7` | `AstraSE18-1.8.7.wsl` | `AstraSE18` |

`make all` builds both versions from the [Makefile](Makefile). `make clean` removes the `dist/` directory and the local Docker images for the selected versions. Building a new image leaves existing WSL installations unchanged.

## Tests and releases

The [GitHub Actions workflow](.github/workflows/astra.yml) compares stable tags matching `1.7.N` and `1.8.N` with the ZIP filenames in the latest release. It ignores `latest`, `uu` and `mg` variants and fails on a downgrade. Run `bash .github/test-versions.sh` to test version selection locally with Bash and jq.

On the default branch (`master`), a daily check runs at 05:37 UTC. An update to either series triggers a build of both. The [Windows test](.github/test-wsl.ps1) installs each image in WSL 2, creates a user, restarts the distribution and checks the OS version, Windows drive access and `sudo`.

Uploading images through Actions and publishing releases require the repository variable `DISTRIBUTE_IMAGES=true`. Otherwise the workflow stops after building on Linux. Pushes to `ci/**` never publish releases. On `master`, scheduled runs and manual runs with `publish` enabled can release new versions only after the WSL tests pass. Each release includes both ZIP files and `SHA256SUMS`.

## Terms of use

Review the [Astra Linux terms](https://astra.ru/info/law/) and the component licenses before using or distributing an image. The English agreement is available inside the image at `/usr/share/license/EULA_SE_EN.txt`. The build scripts and image contents have separate licensing terms.
