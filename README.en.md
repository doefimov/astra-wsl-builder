# Astra Linux for WSL 2

[Русский](README.md) · **English**

[Releases](https://github.com/doefimov/astra-wsl-builder/releases) · [Builds and tests](https://github.com/doefimov/astra-wsl-builder/actions/workflows/astra.yml)

Astra Linux 1.7 and 1.8 images for WSL 2 on x86-64 Windows. Both use [Astra Linux UBI](https://registry.astralinux.ru/) and include Bash and `sudo`. Systemd is disabled by default.

## Install

Installing a `.wsl` file requires [WSL 2.4.4 or newer](https://learn.microsoft.com/windows/wsl/build-custom-distro). Run `wsl --version` to check your version or `wsl --update` to update it.

1. Download the `.wsl` image for your chosen Astra Linux version from the [latest release](https://github.com/doefimov/astra-wsl-builder/releases/latest).
2. In PowerShell, compare the output of `Get-FileHash .\filename.wsl` with the SHA-256 hash in `SHA256SUMS`. Stop if they differ.
3. Double-click the `.wsl` file or install it from PowerShell.

```powershell
wsl --install --from-file .\filename.wsl --version 2
```

On first launch, choose a username and enter your password twice. To open the distribution again, run `wsl -d AstraSE17` or `wsl -d AstraSE18`.

You can install both versions side by side. Installing a new image leaves existing distributions unchanged.

<details>
<summary>Test graphical applications with WSLg</summary>

Run these commands in the Astra Linux terminal.

```bash
sudo apt-get update
sudo apt-get install -y --no-install-recommends x11-utils
xmessage "Hello from Astra Linux"
```

If no window appears, run `wsl --version` in PowerShell and check that WSLg is listed. See [Microsoft’s guide](https://learn.microsoft.com/windows/wsl/tutorials/gui-apps).

</details>

## Build from source

Use GNU Make and Docker Buildx with support for `linux/amd64` and [COPY --exclude](https://docs.docker.com/reference/dockerfile/#copy---exclude). The `make latest` target also requires Bash, curl and jq.

```bash
make latest                   # latest stable versions of 1.7 and 1.8
make all                      # versions from the Makefile
make build17                  # 1.7 only
make build18                  # 1.8 only
make clean                    # remove dist/
```

Use `ASTRA17` and `ASTRA18` to override the versions in the Makefile. The build writes `.wsl` images to `dist/`.

**Why reinstall packages?** Astra UBI configures `dpkg` to skip man pages and translations to save space. Removing these exclusions only affects future installations. To restore the missing files, the builder reinstalls packages that provide them, keeping the installed versions when available. If a version is missing, APT selects a replacement from the image’s configured repositories.

## Tests and releases

[GitHub Actions](.github/workflows/astra.yml) checks for UBI updates daily and builds both images when either series changes. Both images pass through [Microsoft’s WSL validator](https://github.com/microsoft/WSL/blob/master/distributions/validate-modern.py) before upload. The [Windows test](.github/test-wsl.ps1) checks WSL 2 installation, first login, restart, home directory permissions, Windows drive access, DNS, `sudo` and an X11 window through WSLg.

Each release includes the tested images, `SHA256SUMS` and `BUILDINFO.txt` with the commit, UBI digests and package versions.

<details>
<summary>Verify image provenance with GitHub CLI</summary>

```powershell
gh attestation verify .\filename.wsl --repo doefimov/astra-wsl-builder
```

</details>

<details>
<summary>Configure automated releases</summary>

- Set the repository variable `DISTRIBUTE_IMAGES=true` to upload images for Windows tests and allow releases from `master`.
- Branches matching `ci/**` run tests without publishing. Images stay under **Artifacts** for three days.
- Scheduled runs check only `1.7.N` and `1.8.N` tags and fail on a downgrade. Run `bash .github/test-versions.sh` to test version selection locally.
- To release a fix without a UBI update, run the workflow on `master` with `publish` enabled. Other manual runs only test the builds.
- Tags follow `wsl-YYYY.MM.DD.N`, with the UTC date and a daily release number.

</details>
