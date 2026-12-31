[CmdletBinding()]
param(
    [string]$PrgPath,
    [string]$WatchPath
)

$ErrorActionPreference = 'Stop'

function Resolve-GarminAppsPath {
    param([string]$BasePath)

    $resolvedBase = Resolve-Path -LiteralPath $BasePath -ErrorAction SilentlyContinue
    if (-not $resolvedBase) {
        return $null
    }

    $base = $resolvedBase.Path.TrimEnd('\\')
    $candidates = @(
        (Join-Path $base 'GARMIN\APPS'),
        (Join-Path $base 'Garmin\Apps'),
        (Join-Path $base 'APPS'),
        (Join-Path $base 'Apps')
    )

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }

    return $null
}

function Get-ShellSubFolder {
    param(
        [Parameter(Mandatory)]$Folder,
        [Parameter(Mandatory)][string]$Name
    )

    foreach ($item in $Folder.Items()) {
        if ($item.IsFolder -and $item.Name -ieq $Name) {
            return $item.GetFolder
        }
    }

    return $null
}

function Find-GarminAppsInMtpTree {
    param(
        [Parameter(Mandatory)]$Folder,
        [int]$Depth = 0,
        [int]$MaxDepth = 4
    )

    if ($Depth -gt $MaxDepth) {
        return $null
    }

    $garminFolder = Get-ShellSubFolder -Folder $Folder -Name 'GARMIN'
    if ($garminFolder) {
        $appsFolder = Get-ShellSubFolder -Folder $garminFolder -Name 'APPS'
        if ($appsFolder) {
            return $appsFolder
        }
    }

    $appsAtRoot = Get-ShellSubFolder -Folder $Folder -Name 'APPS'
    if ($appsAtRoot) {
        return $appsAtRoot
    }

    foreach ($item in $Folder.Items()) {
        if (-not $item.IsFolder) {
            continue
        }

        $child = $item.GetFolder
        if (-not $child) {
            continue
        }

        $result = Find-GarminAppsInMtpTree -Folder $child -Depth ($Depth + 1) -MaxDepth $MaxDepth
        if ($result) {
            return $result
        }
    }

    return $null
}

function Resolve-MtpGarminAppsFolder {
    param([string]$DeviceNameHint)

    $shell = New-Object -ComObject Shell.Application
    $computer = $shell.Namespace(17)
    if (-not $computer) {
        return $null
    }

    foreach ($device in $computer.Items()) {
        if (-not $device.IsFolder) {
            continue
        }

        $matchesHint = $true
        if ($DeviceNameHint) {
            $matchesHint = $false
            if ($device.Name -like "*$DeviceNameHint*") {
                $matchesHint = $true
            }
        }

        if (-not $matchesHint) {
            continue
        }

        $deviceFolder = $device.GetFolder
        if (-not $deviceFolder) {
            continue
        }

        $appsFolder = Find-GarminAppsInMtpTree -Folder $deviceFolder
        if ($appsFolder) {
            return [pscustomobject]@{
                DeviceName = $device.Name
                Folder = $appsFolder
            }
        }
    }

    return $null
}

function Get-MtpDeviceNames {
    $shell = New-Object -ComObject Shell.Application
    $computer = $shell.Namespace(17)
    if (-not $computer) {
        return @()
    }

    return @(
        $computer.Items() |
            Where-Object { $_.IsFolder } |
            ForEach-Object { $_.Name }
    )
}

function Copy-ToMtpFolder {
    param(
        [Parameter(Mandatory)]$MtpFolder,
        [Parameter(Mandatory)][string]$SourceFile,
        [int]$TimeoutSeconds = 20
    )

    $leaf = Split-Path -Leaf $SourceFile
    $MtpFolder.CopyHere($SourceFile, 16)

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    do {
        Start-Sleep -Milliseconds 300
        $copied = $MtpFolder.ParseName($leaf)
        if ($copied) {
            return $true
        }
    } while ((Get-Date) -lt $deadline)

    return $false
}

$scriptDir = Split-Path -Parent $PSCommandPath
if (-not $PrgPath) {
    $PrgPath = Join-Path $scriptDir '..\\bin\\MipFace.prg'
}
$resolvedPrg = (Resolve-Path $PrgPath).Path
$fileInfo = Get-Item -LiteralPath $resolvedPrg

if ($fileInfo.Length -eq 0) {
    throw "The PRG file is empty: $resolvedPrg"
}

$appsPath = $null
$searchedRoots = @()
$mtpApps = $null
if ($WatchPath) {
    $appsPath = Resolve-GarminAppsPath -BasePath $WatchPath
    if (-not $appsPath) {
        $mtpApps = Resolve-MtpGarminAppsFolder -DeviceNameHint $WatchPath
        if (-not $mtpApps) {
            throw "The provided -WatchPath does not contain GARMIN/APPS and no matching MTP device was found: $WatchPath"
        }
    }
} else {
    $driveRoots = Get-PSDrive -PSProvider FileSystem |
        ForEach-Object { $_.Root }

    $searchedRoots += $driveRoots
    foreach ($root in $driveRoots) {
        $appsPath = Resolve-GarminAppsPath -BasePath $root
        if ($appsPath) {
            break
        }
    }

    if (-not $appsPath) {
        $volumeRoots = Get-Volume -ErrorAction SilentlyContinue |
            Where-Object { $_.DriveLetter -and ($_.FileSystemLabel -match 'GARMIN') } |
            ForEach-Object { "{0}:\\" -f $_.DriveLetter }

        $searchedRoots += $volumeRoots
        foreach ($root in $volumeRoots) {
            $appsPath = Resolve-GarminAppsPath -BasePath $root
            if ($appsPath) {
                break
            }
        }
    }

    if (-not $appsPath) {
        $mtpApps = Resolve-MtpGarminAppsFolder
    }
}

if ($appsPath) {
    $target = Join-Path $appsPath (Split-Path -Leaf $resolvedPrg)
    Copy-Item -LiteralPath $resolvedPrg -Destination $target -Force

    if (-not (Test-Path -LiteralPath $target)) {
        throw "The PRG copy could not be verified at $target"
    }

    $targetInfo = Get-Item -LiteralPath $target
    if ($targetInfo.Length -ne $fileInfo.Length) {
        throw "Copied PRG size mismatch at $target"
    }

    Write-Host "Installed $($targetInfo.Name) at $target"
    Write-Host 'Safely eject the watch, reconnect it if needed, then select the watch face in the watch face menu.'
    exit 0
}

if ($mtpApps) {
    $copied = Copy-ToMtpFolder -MtpFolder $mtpApps.Folder -SourceFile $resolvedPrg
    if (-not $copied) {
        throw "MTP copy timed out for device '$($mtpApps.DeviceName)'. Open the device in Explorer and confirm GARMIN/APPS is visible, then retry."
    }

    Write-Host "Installed $($fileInfo.Name) to MTP device '$($mtpApps.DeviceName)' in GARMIN/APPS"
    Write-Host 'Safely eject the watch, reconnect it if needed, then select the watch face in the watch face menu.'
    exit 0
}

if (-not $appsPath -and -not $mtpApps) {
    $scanned = if ($searchedRoots.Count -gt 0) { ($searchedRoots | Sort-Object -Unique) -join ', ' } else { 'none' }
    $mtpNames = Get-MtpDeviceNames
    $mtpText = if ($mtpNames.Count -gt 0) { $mtpNames -join ', ' } else { 'none' }
    throw "Could not find GARMIN/APPS. Scanned roots: $scanned. Visible portable devices: $mtpText."
}
