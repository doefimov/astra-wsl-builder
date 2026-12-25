$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$env:WSL_UTF8 = '1'
wsl.exe --version

function Test-AstraImage([string]$version, [int]$wslVersion) {
    $base = "AstraSE1$($version[2])-$version"
    $name = "Test-WSL$wslVersion-$([guid]::NewGuid())"

    wsl.exe --install --from-file "${base}-amd64.wsl" --name $name --version $wslVersion --no-launch
    try {
        $distributions = wsl.exe --list --verbose
        $distributions
        if (-not ($distributions -match "$name\s+\S+\s+$wslVersion\s*$")) { throw "Expected WSL $wslVersion for $name" }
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
        $uid = wsl.exe -d $name --exec id -u
        if ($uid -ne '1000') { throw "Expected UID 1000 in $name, got $uid" }
        # Astra 1.8's stat requires statx, which WSL 1 lacks.
        $homeInfo = wsl.exe -d $name --exec sh -c 'find "$HOME" -maxdepth 0 -type d -printf "%U:%m"'
        if ($homeInfo -ne "${uid}:700") { throw "Unexpected home owner or mode in $name ($homeInfo)" }
        wsl.exe -d $name --exec test -r /mnt/c/Windows/System32/cmd.exe
        wsl.exe -d $name --exec getent ahostsv4 github.com
        wsl.exe -d $name -u root --exec grep -Fx $version /etc/astra_version
        wsl.exe -d $name -u root --exec /usr/sbin/visudo -c
        "$password`n" | wsl.exe -d $name --exec sudo -S -k bash -ec 'test "$(id -u)" = 0'
        if ($wslVersion -eq 1) { return }

        wsl.exe -d $name --exec sh -c 'echo "DISPLAY=$DISPLAY WAYLAND_DISPLAY=$WAYLAND_DISPLAY XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR"; ls -ld /mnt/wslg /tmp/.X11-unix /mnt/wslg/.X11-unix'
        wsl.exe -d $name -u root --exec apt-get -o Acquire::Retries=2 update -qq
        wsl.exe -d $name -u root --exec env DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=2 install -qqy --no-install-recommends x11-utils x11-apps
        wsl.exe -d $name --exec timeout 45 bash .github/test-wslg.sh
    } finally {
        wsl.exe --unregister $name
    }
}

foreach ($wslVersion in 1, 2) {
    foreach ($version in $env:V17, $env:V18) {
        Test-AstraImage $version $wslVersion
    }
}
