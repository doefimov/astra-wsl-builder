$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$env:WSL_UTF8 = '1'
wsl.exe --version

function Test-AstraImage([string]$distro, [string]$version) {
    $name = "Test-$distro-$([guid]::NewGuid())"
    wsl.exe --install --from-file "$distro-$version-amd64.wsl" --name $name --version 2 --no-launch
    try {
        $distributions = wsl.exe --list --verbose
        $distributions
        if (-not ($distributions -match "$name\s+\S+\s+2\s*$")) { throw "Expected WSL 2 for $name" }
        $password = [guid]::NewGuid().ToString() + 'A1!'
        # Keep PowerShell's final CRLF out of the Linux shell commands.
        $firstBoot = "wsltest`n`n`n$password`n$password`necho first-user=`$(id -un)`nexit`n#" | wsl.exe -d $name 2>&1
        $firstBoot
        if (-not ($firstBoot -match '^first-user=wsltest$')) { throw "Wrong first user in $name" }
        if ($firstBoot -match 'Unknown device') { throw "Drive warning during setup of $name" }
        wsl.exe --terminate $name
        $restart = wsl.exe -d $name --exec id -un 2>&1
        $restart
        if ($restart -match 'Unknown device') { throw "Drive warning on restart of $name" }
        if (-not ($restart -match '^wsltest$')) { throw "Wrong user after restarting $name" }
        wsl.exe -d $name --exec grep -vx systemd /proc/1/comm
        $uid = wsl.exe -d $name --exec id -u
        if ($uid -ne '1000') { throw "Expected UID 1000 in $name, got $uid" }
        $homeInfo = wsl.exe -d $name --exec sh -c 'test -d "$HOME" && stat -c %u:%a "$HOME"'
        if ($homeInfo -ne "${uid}:700") { throw "Unexpected home owner or mode in $name ($homeInfo)" }
        wsl.exe -d $name --exec test -r /mnt/c/Windows/System32/cmd.exe
        wsl.exe -d $name --exec getent ahostsv4 github.com
        wsl.exe -d $name -u root --exec grep -Fx $version /etc/astra_version
        wsl.exe -d $name -u root --exec /usr/sbin/visudo -c
        "$password`n" | wsl.exe -d $name --exec sudo -S -k bash -ec 'test "$(id -u)" = 0'

        wsl.exe -d $name --exec bash .github/test-packages.sh
        wsl.exe -d $name --exec sh -c 'echo "DISPLAY=$DISPLAY WAYLAND_DISPLAY=$WAYLAND_DISPLAY XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR"; ls -ld "$HOME" /mnt/wslg /tmp/.X11-unix /mnt/wslg/.X11-unix'
        wsl.exe -d $name -u root --exec apt-get -o Acquire::Retries=2 update -qq
        wsl.exe -d $name -u root --exec env DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=2 install -qqy --no-install-recommends x11-utils x11-apps
        wsl.exe -d $name --exec man -w xmessage
        wsl.exe -d $name --exec timeout 45 bash .github/test-wslg.sh
    } finally {
        wsl.exe --unregister $name
    }
}

Test-AstraImage AstraSE17 $env:V17
Test-AstraImage AstraSE18 $env:V18
