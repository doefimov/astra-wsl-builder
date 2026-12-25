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
        $firstBoot = "wsltest`n`n`n$password`n$password`necho first-user=`$(id -un)`nexit`n#" | wsl.exe -d $name 2>&1
        $firstBoot
        if (-not ($firstBoot -match '^first-user=wsltest$')) { throw "Wrong first user in $name" }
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

# One-time WSL 1 compatibility probe on the disposable Windows runner.
try { Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux | Format-List FeatureName,State } catch { Write-Warning "$_" }
foreach ($image in Get-ChildItem *.wsl) {
    $name = "WSL1-$([guid]::NewGuid())"
    try {
        wsl.exe --install --from-file $image.FullName --name $name --version 1 --no-launch
        try {
            $password = [guid]::NewGuid().ToString() + 'A1!'
            "wsltest`n$password`n$password`nid`nexit`n#" | wsl.exe -d $name
            wsl.exe --terminate $name
            wsl.exe --list --verbose
            wsl.exe -d $name --exec bash -ec 'uname -r; id; cat /etc/astra_version; test "$(id -un)" = wsltest; test -r /mnt/c/Windows/System32/cmd.exe; getent ahostsv4 github.com'
            "$password`n" | wsl.exe -d $name --exec sudo -S -k id
            Write-Host "WSL 1 passed on $image"
        } finally {
            wsl.exe --unregister $name
        }
    } catch { Write-Warning "WSL 1 probe for $image failed. $_" }
}
