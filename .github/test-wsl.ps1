$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
wsl.exe --version

foreach ($version in @($env:V17, $env:V18)) {
    $base = "AstraSE1$($version[2])-$version"
    $name = "Test-$base"
    Expand-Archive "$base.zip" .
    wsl.exe --install --from-file "$base.wsl" --name $name --version 2 --no-launch
    try {
        $password = [guid]::NewGuid().ToString() + 'A1!'
        "wsltest`n$password`n$password`nexit`n" | wsl.exe -d $name
        wsl.exe --terminate $name
        wsl.exe -d $name -- bash -ec 'test "$(id -u)" = 1000 && test "$(id -un)" = wsltest && grep -qi WSL2 /proc/sys/kernel/osrelease'
        wsl.exe -d $name -u root -- grep -Fx $version /etc/astra_version
        wsl.exe -d $name -u root -- visudo -c
        $password | wsl.exe -d $name -- sudo -S -k id -u
    } finally {
        wsl.exe --unregister $name
    }
}
