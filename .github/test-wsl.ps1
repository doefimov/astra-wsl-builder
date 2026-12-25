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
        "wsltest`n`n`n$password`n$password`nexit`n#" | wsl.exe -d $name
        wsl.exe --terminate $name
        wsl.exe -d $name --exec bash -ec 'test "$(id -u)" = 1000 && test "$(id -un)" = wsltest && grep -qi WSL2 /proc/sys/kernel/osrelease'
        wsl.exe -d $name --exec test -r /mnt/c/Windows/System32/cmd.exe
        wsl.exe -d $name --exec getent ahostsv4 github.com
        wsl.exe -d $name -u root --exec grep -Fx $version /etc/astra_version
        wsl.exe -d $name -u root --exec /usr/sbin/visudo -c
        "$password`n" | wsl.exe -d $name --exec sudo -S -k bash -ec 'test "$(id -u)" = 0'
    } finally {
        wsl.exe --unregister $name
    }
}
