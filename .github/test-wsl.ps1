$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$env:WSL_UTF8 = '1'
wsl.exe --version

foreach ($version in @($env:V17, $env:V18)) {
    $base = "AstraSE1$($version[2])-$version"
    $name = "Test-$base-$([guid]::NewGuid())"

    wsl.exe --install --from-file "${base}-amd64.wsl" --name $name --version 2 --no-launch
    try {
        $password = [guid]::NewGuid().ToString() + 'A1!'
        # Keep PowerShell's final CRLF out of the Linux shell commands.
        $firstBoot = "wsltest`n`n`n$password`n$password`nexit`n#" | wsl.exe -d $name 2>&1
        $firstBoot
        if ($firstBoot -match 'Unknown device') { throw "Drive warning during setup of $name" }
        wsl.exe --terminate $name
        $restart = wsl.exe -d $name --exec bash -ec 'test "$(id -u)" = 1000 && test "$(id -un)" = wsltest && grep -qi WSL2 /proc/sys/kernel/osrelease' 2>&1
        $restart
        if ($restart -match 'Unknown device') { throw "Drive warning on restart of $name" }
        wsl.exe -d $name --exec test -r /mnt/c/Windows/System32/cmd.exe
        wsl.exe -d $name --exec getent ahostsv4 github.com
        wsl.exe -d $name -u root --exec grep -Fx $version /etc/astra_version
        wsl.exe -d $name -u root --exec /usr/sbin/visudo -c
        "$password`n" | wsl.exe -d $name --exec sudo -S -k bash -ec 'test "$(id -u)" = 0'
        wsl.exe -d $name --exec sh -c 'echo "DISPLAY=$DISPLAY WAYLAND_DISPLAY=$WAYLAND_DISPLAY XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR"; ls -ld /mnt/wslg /tmp/.X11-unix /mnt/wslg/.X11-unix'
        wsl.exe -d $name -u root --exec apt-get -o Acquire::Retries=2 update -qq
        wsl.exe -d $name -u root --exec env DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=2 install -qqy --no-install-recommends x11-utils x11-apps
        wsl.exe -d $name --exec timeout 45 bash .github/test-wslg.sh
    } finally {
        wsl.exe --unregister $name
    }
}
