#Requires -Version 5.1
<#
.SYNOPSIS
    AIUniBOX E11 Ubuntu U盘烧录工具（Windows）
.DESCRIPTION
    1) 枚举 USB 磁盘（排除系统盘/启动盘），由用户明确选择目标 U 盘；
    2) 清空该 U 盘原有分区/卷（格式化效果）后，把 E11 Ubuntu U 盘镜像
       (e11-ubuntu-usb.img / e11-ubuntu-usb.img.zst) 流式写入 U 盘；
    3) 支持 .sha256 旁文件校验、写入后回读校验，完成后将 U 盘在 Windows 中脱机。
    需要管理员权限（脚本会自动请求 UAC 提升）。
.PARAMETER ImagePath
    镜像文件 .img 或 .img.zst（GUI 模式下可在窗口中选择）。
.PARAMETER DiskNumber
    目标 USB 磁盘编号（GUI 模式下可在下拉框选择）。
.PARAMETER NoGui
    无界面模式（仍需 -ImagePath 与 -DiskNumber，建议配合 -Yes）。
.PARAMETER Verify
    写入后回读并比较 SHA256。
.PARAMETER Yes
    无界面模式跳过交互确认。
#>
[CmdletBinding()]
param(
    [string]$ImagePath = '',
    [int]$DiskNumber = -1,
    [switch]$NoGui,
    [switch]$Verify,
    [switch]$Yes
)

$ErrorActionPreference = 'Stop'
$script:UI = $null

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p = New-Object Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdmin)) {
    if ($NoGui) {
        Write-Error '需要管理员权限：请以管理员身份打开终端后重试。'
        exit 1
    }
    $exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $argLine = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$PSCommandPath`""
    if ($ImagePath) { $argLine += " -ImagePath `"$ImagePath`"" }
    if ($DiskNumber -ge 0) { $argLine += " -DiskNumber $DiskNumber" }
    if ($Verify) { $argLine += ' -Verify' }
    try {
        Start-Process -FilePath $exe -Verb RunAs -ArgumentList $argLine | Out-Null
    } catch {
        Write-Error "无法请求管理员权限（UAC 被拒绝？）: $($_.Exception.Message)"
        exit 1
    }
    exit 0
}

function Format-Size {
    param([double]$Bytes)
    if ($Bytes -ge 1GB) { return [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:N2} GiB', ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:N1} MiB', ($Bytes / 1MB)) }
    if ($Bytes -ge 1KB) { return [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:N1} KiB', ($Bytes / 1KB)) }
    return "$Bytes B"
}

function Write-Log {
    param([string]$Message)
    $line = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $Message
    if ($script:UI) {
        try {
            $script:UI.Log.AppendText($line + "`r`n")
            $script:UI.Log.SelectionStart = $script:UI.Log.TextLength
            $script:UI.Log.ScrollToCaret()
            [Windows.Forms.Application]::DoEvents()
        } catch { }
    } else {
        Write-Host $line
    }
}

function Set-Status {
    param([string]$Text)
    if ($script:UI) {
        try { $script:UI.Status.Text = $Text; [Windows.Forms.Application]::DoEvents() } catch { }
    } else {
        Write-Host "[*] $Text"
    }
}

function Update-FlashProgress {
    param([UInt64]$Written, $Total, [double]$ElapsedSeconds)
    $mb = $Written / 1MB
    $speed = 0.0
    if ($ElapsedSeconds -gt 0.2) { $speed = ($Written / 1MB) / $ElapsedSeconds }
    if ($script:UI) {
        try {
            if ($Total -and $Total -gt 0) {
                $pct = [int](($Written * 100) / $Total)
                if ($pct -gt 100) { $pct = 100 }
                if ($script:UI.Progress.Style -ne [Windows.Forms.ProgressBarStyle]::Continuous) {
                    $script:UI.Progress.Style = [Windows.Forms.ProgressBarStyle]::Continuous
                }
                $script:UI.Progress.Value = $pct
                $script:UI.Status.Text = ('正在写入... {0:N0} MiB / {1:N2} GiB ({2}%)，{3:N1} MB/s' -f $mb, ($Total / 1GB), $pct, $speed)
            } else {
                if ($script:UI.Progress.Style -ne [Windows.Forms.ProgressBarStyle]::Marquee) {
                    $script:UI.Progress.Style = [Windows.Forms.ProgressBarStyle]::Marquee
                }
                $script:UI.Status.Text = ('正在写入... {0:N0} MiB，{1:N1} MB/s' -f $mb, $speed)
            }
            [Windows.Forms.Application]::DoEvents()
        } catch { }
    }
}

function Get-ZstdContentSize {
    param([string]$Path)
    $fs = $null
    try {
        $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        $hdr = New-Object byte[] 18
        $n = $fs.Read($hdr, 0, $hdr.Length)
        if ($n -lt 6) { return $null }
        if (-not ($hdr[0] -eq 0x28 -and $hdr[1] -eq 0xB5 -and $hdr[2] -eq 0x2F -and $hdr[3] -eq 0xFD)) { return $null }
        $fhd = [int]$hdr[4]
        $single = (($fhd -band 0x20) -ne 0)
        $fcsFlag = (($fhd -shr 6) -band 3)
        $dictFlag = ($fhd -band 3)
        $pos = 5
        if (-not $single) { $pos += 1 }
        switch ($dictFlag) {
            0 { }
            1 { $pos += 1 }
            2 { $pos += 2 }
            3 { $pos += 4 }
        }
        $fcsSize = 0
        switch ($fcsFlag) {
            0 { if ($single) { $fcsSize = 1 } else { $fcsSize = 0 } }
            1 { $fcsSize = 2 }
            2 { $fcsSize = 4 }
            3 { $fcsSize = 8 }
        }
        if ($fcsSize -eq 0) { return $null }
        if ($n -lt ($pos + $fcsSize)) { return $null }
        [UInt64]$val = 0
        for ($i = 0; $i -lt $fcsSize; $i++) {
            $val = $val -bor ([UInt64]$hdr[$pos + $i] -shl (8 * $i))
        }
        if ($fcsSize -eq 2) { $val = $val + 256 }
        if ($val -le 0) { return $null }
        return $val
    } catch {
        return $null
    } finally {
        if ($fs) { try { $fs.Close() } catch { } }
    }
}

function Get-Sha256Sidecar {
    param([string]$Path)
    $cand = "$Path.sha256"
    if (-not (Test-Path -LiteralPath $cand -PathType Leaf)) { return $null }
    try {
        $txt = Get-Content -LiteralPath $cand -TotalCount 3 -ErrorAction Stop
        foreach ($line in $txt) {
            if ($line -match '^\s*([0-9A-Fa-f]{64})\b') { return $Matches[1].ToUpperInvariant() }
        }
    } catch { }
    return $null
}

function Find-ZstdExe {
    $cands = @()
    if ($PSScriptRoot) {
        $cands += (Join-Path $PSScriptRoot 'zstd.exe')
        $cands += (Join-Path $PSScriptRoot 'bin\zstd.exe')
    }
    foreach ($c in $cands) {
        if (Test-Path -LiteralPath $c -PathType Leaf) { return (Resolve-Path -LiteralPath $c).Path }
    }
    foreach ($name in @('zstd.exe', 'zstd')) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source) { return $cmd.Source }
    }
    return $null
}

function Get-UsbDisks {
    $list = @()
    try {
        $all = Get-Disk -ErrorAction Stop
        foreach ($d in $all) {
            if ($d.BusType -eq 'USB' -and -not $d.IsSystem -and -not $d.IsBoot -and $d.Size -gt 0) {
                $list += $d
            }
        }
    } catch {
        Write-Log "枚举磁盘失败: $($_.Exception.Message)"
    }
    return @($list | Sort-Object Number)
}

function Dismount-DiskVolumes {
    param([int]$Number)
    try {
        Get-Partition -DiskNumber $Number -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.DriveLetter) {
                $dl = [char]$_.DriveLetter
                try { Dismount-Volume -DriveLetter $dl -Force -Confirm:$false -ErrorAction Stop } catch {
                    try { & mountvol.exe ($dl.ToString() + ':') /p 2>$null | Out-Null } catch { }
                }
            }
        }
    } catch { }
}

function Invoke-UsbFlash {
    param(
        [int]$Number,
        [string]$Path,
        [bool]$DoVerify,
        $SelectedDisk
    )

    $disk = Get-Disk -Number $Number -ErrorAction Stop
    if ($disk.IsSystem -or $disk.IsBoot) { throw "拒绝写入系统盘/启动盘（磁盘 $Number）" }
    if ($disk.BusType -ne 'USB') { throw "磁盘 $Number 不是 USB 设备（BusType=$($disk.BusType)），拒绝写入" }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "镜像文件不存在: $Path" }

    $img = Get-Item -LiteralPath $Path
    $isZst = ($img.Extension -ieq '.zst')
    $zstd = $null
    [UInt64]$uncompSize = 0
    if ($isZst) {
        $zstd = Find-ZstdExe
        if (-not $zstd) {
            throw '写入 .img.zst 需要 zstd.exe。请使用 Release 的 e11-usb-flasher zip（已内置 zstd.exe），或先用 7-Zip 解压为 .img 后再选择 .img。'
        }
        $sz = Get-ZstdContentSize -Path $img.FullName
        if ($sz) { $uncompSize = [UInt64]$sz }
        if ($uncompSize -gt 0 -and [UInt64]$disk.Size -lt $uncompSize) {
            throw ("U 盘容量不足：镜像解压后约 {0}，U 盘仅 {1}" -f (Format-Size $uncompSize), (Format-Size $disk.Size))
        }
    } else {
        $uncompSize = [UInt64]$img.Length
        if ([UInt64]$disk.Size -lt $uncompSize) {
            throw ("U 盘容量不足：镜像 {0}，U 盘仅 {1}" -f (Format-Size $uncompSize), (Format-Size $disk.Size))
        }
    }

    if ($SelectedDisk -and $SelectedDisk.UniqueId -ne $disk.UniqueId) { throw '目标已变化，请刷新磁盘列表' }
    if ($disk.LogicalSectorSize -ne 512 -or $disk.IsReadOnly) { throw '需要可写的 512 字节逻辑扇区 USB 盘' }
    if ($uncompSize -ne 11205083136) { throw '镜像长度不符合 RC8 USB 布局' }
    $extra = ''
    if ($uncompSize -gt 0) { $extra = ', 解压后 ' + (Format-Size $uncompSize) }
    Write-Log ("镜像文件: {0} ({1}{2})" -f $img.Name, (Format-Size $img.Length), $extra)
    Write-Log ("目标磁盘: 磁盘 {0} | {1} | {2} | BusType={3}" -f $disk.Number, $disk.FriendlyName, (Format-Size $disk.Size), $disk.BusType)

    $expect = Get-Sha256Sidecar -Path $img.FullName
    if ($expect) {
        Set-Status '校验镜像文件 SHA256...'
        Write-Log "发现 $($img.Name).sha256，校验压缩文件 SHA256..."
        $actual = (Get-FileHash -LiteralPath $img.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
        if ($actual -ne $expect) {
            throw "镜像文件 SHA256 不匹配：期望 $expect，实际 $actual（下载不完整或文件损坏）"
        }
        Write-Log "镜像 SHA256 正确: $actual"
    } else {
        if ($isZst) { throw '请同时下载同名 .sha256 校验文件并放在镜像旁' }
        Write-Log '裸镜像需事先核对来源和摘要'
    }

    $current = Get-Disk -Number $Number -ErrorAction Stop
    if ($current.IsBoot -or $current.IsSystem -or $current.BusType -ne 'USB' -or
        $current.UniqueId -ne $disk.UniqueId -or $current.Size -ne $disk.Size -or
        $current.SerialNumber -ne $disk.SerialNumber -or $current.IsReadOnly) {
        throw '目标磁盘变化，请刷新并重新确认'
    }
    Set-Status '清理 U 盘分区/卷...'
    Write-Log '清空 U 盘原有分区表与数据（不可恢复）...'
    try { Set-Disk -Number $Number -IsOffline $false -ErrorAction SilentlyContinue } catch { }
    Dismount-DiskVolumes -Number $Number
    try {
        Clear-Disk -Number $Number -RemoveData -RemoveOEM -Confirm:$false -ErrorAction Stop
    } catch {
        throw "清空磁盘失败（请关闭资源管理器/DiskGenius 等占用该盘的窗口后重试）: $($_.Exception.Message)"
    }
    Update-Disk -Number $Number -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 800

    $devPath = '\\.\PhysicalDrive' + $Number
    $fs = $null
    $src = $null
    $proc = $null
    try {
        $fs = [System.IO.File]::Open($devPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        $fs.Position = 0
        $buf = New-Object byte[] (4 * 1024 * 1024)
        $sha = [System.Security.Cryptography.SHA256]::Create()
        [UInt64]$written = 0
        $watch = [System.Diagnostics.Stopwatch]::StartNew()
        $lastUi = [DateTime]::UtcNow

        if ($script:UI) {
            $script:UI.Progress.Style = [Windows.Forms.ProgressBarStyle]::Continuous
            $script:UI.Progress.Value = 0
        }

        if ($isZst) {
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = $zstd
            $psi.Arguments = '-d -c -q --no-progress "' + $img.FullName + '"'
            $psi.UseShellExecute = $false
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError = $true
            $psi.CreateNoWindow = $true
            $proc = [System.Diagnostics.Process]::Start($psi)
            $errTask = $proc.StandardError.ReadToEndAsync()
            $outStream = $proc.StandardOutput.BaseStream
            while ($true) {
                $n = 0
                while ($n -lt $buf.Length) {
                    $part = $outStream.Read($buf, $n, $buf.Length - $n)
                    if ($part -eq 0) { break }
                    $n += $part
                }
                if ($n -eq 0) { break }
                if (($n % 512) -or ($written + $n -gt $uncompSize)) { throw '解压长度异常' }
                $fs.Write($buf, 0, $n)
                [void]$sha.TransformBlock($buf, 0, $n, $buf, 0)
                $written += [UInt64]$n
                $now = [DateTime]::UtcNow
                if (($now - $lastUi).TotalMilliseconds -ge 150) {
                    Update-FlashProgress -Written $written -Total $uncompSize -ElapsedSeconds $watch.Elapsed.TotalSeconds
                    $lastUi = $now
                }
            }
            $proc.WaitForExit()
            if ($proc.ExitCode -ne 0) {
                $err = ''
                try { $err = $errTask.Result } catch { }
                throw "zstd 解压失败（exit $($proc.ExitCode)）: $err"
            }
        } else {
            $src = [System.IO.File]::OpenRead($img.FullName)
            while (($n = $src.Read($buf, 0, $buf.Length)) -gt 0) {
                $fs.Write($buf, 0, $n)
                [void]$sha.TransformBlock($buf, 0, $n, $buf, 0)
                $written += [UInt64]$n
                $now = [DateTime]::UtcNow
                if (($now - $lastUi).TotalMilliseconds -ge 150) {
                    Update-FlashProgress -Written $written -Total $uncompSize -ElapsedSeconds $watch.Elapsed.TotalSeconds
                    $lastUi = $now
                }
            }
        }

        if ($written -ne $uncompSize) { throw '镜像写入长度异常' }
        [void]$sha.TransformFinalBlock((New-Object byte[] 0), 0, 0)
        $writeHash = ([BitConverter]::ToString($sha.Hash)).Replace('-', '').ToUpperInvariant()
        $fs.Flush($true)
        $fs.Close()
        $fs = $null
        $watch.Stop()
        Update-FlashProgress -Written $written -Total $written -ElapsedSeconds $watch.Elapsed.TotalSeconds
        $avg = ($written / 1MB) / [Math]::Max($watch.Elapsed.TotalSeconds, 0.1)
        Write-Log ("写入完成: {0:N0} 字节 ({1})，耗时 {2:N0} 秒，平均 {3:N1} MB/s" -f $written, (Format-Size $written), $watch.Elapsed.TotalSeconds, $avg)
        Write-Log "写入数据 SHA256: $writeHash"

        if ($DoVerify) {
            Set-Status '回读校验 U 盘（可能需要数分钟）...'
            Write-Log '开始回读 U 盘并计算 SHA256...'
            $rfs = [System.IO.File]::Open($devPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
            try {
                $rsha = [System.Security.Cryptography.SHA256]::Create()
                [UInt64]$remain = $written
                [UInt64]$readDone = 0
                $vwatch = [System.Diagnostics.Stopwatch]::StartNew()
                $lastUi = [DateTime]::UtcNow
                while ($remain -gt 0) {
                    $want = [int][Math]::Min([UInt64]$buf.Length, $remain)
                    $n = $rfs.Read($buf, 0, $want)
                    if ($n -le 0) { throw "回读提前结束（剩余 $remain 字节）" }
                    [void]$rsha.TransformBlock($buf, 0, $n, $buf, 0)
                    $remain -= [UInt64]$n
                    $readDone += [UInt64]$n
                    $now = [DateTime]::UtcNow
                    if (($now - $lastUi).TotalMilliseconds -ge 250) {
                        $pct = [int](($readDone * 100) / $written)
                        if ($script:UI) {
                            $script:UI.Progress.Value = [Math]::Min(100, $pct)
                            $script:UI.Status.Text = ("回读校验... {0:N0} MiB / {1:N2} GiB ({2}%)" -f ($readDone / 1MB), ($written / 1GB), $pct)
                            [Windows.Forms.Application]::DoEvents()
                        }
                        $lastUi = $now
                    }
                }
                [void]$rsha.TransformFinalBlock((New-Object byte[] 0), 0, 0)
                $readHash = ([BitConverter]::ToString($rsha.Hash)).Replace('-', '').ToUpperInvariant()
                if ($readHash -ne $writeHash) {
                    throw "回读校验失败：U 盘内容与写入数据不一致（写入 $writeHash / 回读 $readHash）"
                }
                Write-Log "回读校验通过: $readHash"
                Write-Log ("回读总耗时 {0:N0} 秒" -f $vwatch.Elapsed.TotalSeconds)
            } finally {
                if ($rfs) { try { $rfs.Close() } catch { } }
            }
        }

        try { Update-Disk -Number $Number -ErrorAction SilentlyContinue } catch { }
        try { Set-Disk -Number $Number -IsOffline $true -ErrorAction SilentlyContinue } catch { }
        Write-Log '完成。已将 U 盘在 Windows 中设为脱机（避免系统提示格式化），现在可以安全拔出。'
        Write-Log '把 U 盘插到 E11 的蓝色 USB-A（USB 3.0）口上电：U-Boot 会先尝试 usb0 启动。'
    } finally {
        if ($fs) { try { $fs.Close() } catch { } }
        if ($src) { try { $src.Close() } catch { } }
        if ($proc) {
            try { if (-not $proc.HasExited) { $proc.Kill() } } catch { }
            try { $proc.Dispose() } catch { }
        }
    }
}

if ($NoGui) {
    if (-not $ImagePath) { Write-Error '缺少 -ImagePath'; exit 2 }
    if ($DiskNumber -lt 0) { Write-Error '缺少 -DiskNumber'; exit 2 }
    if (-not $Yes) {
        $ans = Read-Host "将清空 USB 磁盘 $DiskNumber 并写入 $ImagePath，输入 YES 继续"
        if ($ans -ne 'YES') { Write-Host '已取消'; exit 1 }
    }
    try {
        Invoke-UsbFlash -Number $DiskNumber -Path $ImagePath -DoVerify ([bool]$Verify)
        exit 0
    } catch {
        Write-Error "失败: $($_.Exception.Message)"
        exit 1
    }
}

# ---------------- GUI ----------------
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object Windows.Forms.Form
$form.Text = 'AIUniBOX E11 · Ubuntu U盘烧录工具'
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.ClientSize = New-Object Drawing.Size(800, 640)
$form.Font = New-Object Drawing.Font('Microsoft YaHei UI', 9)

$title = New-Object Windows.Forms.Label
$title.Text = 'AIUniBOX E11 · Ubuntu U盘烧录工具'
$title.Font = New-Object Drawing.Font('Microsoft YaHei UI', 13, [Drawing.FontStyle]::Bold)
$title.AutoSize = $true
$title.Location = New-Object Drawing.Point(16, 12)
$form.Controls.Add($title)

$sub = New-Object Windows.Forms.Label
$sub.Text = '仅列出 USB 磁盘（排除系统盘）。会先清空所选 U 盘原有分区/卷，再把镜像（GPT + boot + rootfs）写入 U 盘。'
$sub.ForeColor = [Drawing.Color]::DimGray
$sub.AutoSize = $true
$sub.Location = New-Object Drawing.Point(16, 40)
$form.Controls.Add($sub)

$lblImg = New-Object Windows.Forms.Label
$lblImg.Text = '镜像文件（.img 或 .img.zst；Release 内为 e11-ubuntu-usb.img.zst）：'
$lblImg.AutoSize = $true
$lblImg.Location = New-Object Drawing.Point(16, 74)
$form.Controls.Add($lblImg)

$imgBox = New-Object Windows.Forms.TextBox
$imgBox.Location = New-Object Drawing.Point(16, 96)
$imgBox.Size = New-Object Drawing.Size(660, 24)
$form.Controls.Add($imgBox)

$btnBrowse = New-Object Windows.Forms.Button
$btnBrowse.Text = '浏览...'
$btnBrowse.Location = New-Object Drawing.Point(684, 94)
$btnBrowse.Size = New-Object Drawing.Size(100, 28)
$form.Controls.Add($btnBrowse)

$lblDisk = New-Object Windows.Forms.Label
$lblDisk.Text = '目标 U 盘：'
$lblDisk.AutoSize = $true
$lblDisk.Location = New-Object Drawing.Point(16, 134)
$form.Controls.Add($lblDisk)

$diskCombo = New-Object Windows.Forms.ComboBox
$diskCombo.Location = New-Object Drawing.Point(16, 156)
$diskCombo.Size = New-Object Drawing.Size(660, 26)
$diskCombo.DropDownStyle = 'DropDownList'
$form.Controls.Add($diskCombo)

$btnRefresh = New-Object Windows.Forms.Button
$btnRefresh.Text = '刷新磁盘'
$btnRefresh.Location = New-Object Drawing.Point(684, 154)
$btnRefresh.Size = New-Object Drawing.Size(100, 28)
$form.Controls.Add($btnRefresh)

$diskInfo = New-Object Windows.Forms.Label
$diskInfo.Text = ''
$diskInfo.ForeColor = [Drawing.Color]::DimGray
$diskInfo.AutoSize = $true
$diskInfo.Location = New-Object Drawing.Point(16, 188)
$form.Controls.Add($diskInfo)

$chkConfirm = New-Object Windows.Forms.CheckBox
$chkConfirm.Text = '我已确认：所选 U 盘上的全部数据将被永久清空，且无法恢复（请先备份 U 盘里的文件）'
$chkConfirm.AutoSize = $true
$chkConfirm.Location = New-Object Drawing.Point(16, 216)
$form.Controls.Add($chkConfirm)

$chkVerify = New-Object Windows.Forms.CheckBox
$chkVerify.Text = '写入后回读 U 盘并校验 SHA256（更稳妥，但会明显增加等待时间）'
$chkVerify.AutoSize = $true
$chkVerify.Checked = $true
$chkVerify.Location = New-Object Drawing.Point(16, 242)
$form.Controls.Add($chkVerify)

$btnFlash = New-Object Windows.Forms.Button
$btnFlash.Text = '开始格式化并写入 U 盘'
$btnFlash.Font = New-Object Drawing.Font('Microsoft YaHei UI', 10, [Drawing.FontStyle]::Bold)
$btnFlash.Location = New-Object Drawing.Point(16, 276)
$btnFlash.Size = New-Object Drawing.Size(250, 40)
$form.Controls.Add($btnFlash)

$btnCancel = New-Object Windows.Forms.Button
$btnCancel.Text = '退出'
$btnCancel.Location = New-Object Drawing.Point(684, 276)
$btnCancel.Size = New-Object Drawing.Size(100, 40)
$form.Controls.Add($btnCancel)

$progress = New-Object Windows.Forms.ProgressBar
$progress.Location = New-Object Drawing.Point(16, 330)
$progress.Size = New-Object Drawing.Size(768, 20)
$progress.Minimum = 0
$progress.Maximum = 100
$form.Controls.Add($progress)

$status = New-Object Windows.Forms.Label
$status.Text = '就绪'
$status.AutoSize = $false
$status.Location = New-Object Drawing.Point(16, 356)
$status.Size = New-Object Drawing.Size(768, 20)
$form.Controls.Add($status)

$logBox = New-Object Windows.Forms.TextBox
$logBox.Location = New-Object Drawing.Point(16, 382)
$logBox.Size = New-Object Drawing.Size(768, 244)
$logBox.Multiline = $true
$logBox.ReadOnly = $true
$logBox.ScrollBars = 'Vertical'
$logBox.Font = New-Object Drawing.Font('Consolas', 9)
$form.Controls.Add($logBox)

$script:UI = @{
    Form     = $form
    Log      = $logBox
    Status   = $status
    Progress = $progress
}
$script:Disks = @()

function Update-DiskList {
    $script:Disks = @(Get-UsbDisks)
    $diskCombo.Items.Clear()
    foreach ($d in $script:Disks) {
        $line = '磁盘 {0} · {1} · {2}' -f $d.Number, $d.FriendlyName, (Format-Size $d.Size)
        [void]$diskCombo.Items.Add($line)
    }
    if ($diskCombo.Items.Count -gt 0) {
        $idx = 0
        if ($DiskNumber -ge 0) {
            for ($i = 0; $i -lt $script:Disks.Count; $i++) {
                if ($script:Disks[$i].Number -eq $DiskNumber) { $idx = $i; break }
            }
        }
        $diskCombo.SelectedIndex = $idx
        $diskInfo.Text = '请再次核对品牌与容量，避免误选其他 U 盘。'
    } else {
        $diskInfo.Text = '未发现 USB 磁盘（请插入 U 盘后点击“刷新磁盘”；系统盘不会列出）。'
    }
}

$btnBrowse.Add_Click({
    $dlg = New-Object Windows.Forms.OpenFileDialog
    $dlg.Title = '选择 E11 Ubuntu U 盘镜像'
    $dlg.Filter = 'U盘镜像 (*.img.zst;*.img;*.zst)|*.img.zst;*.img;*.zst|所有文件 (*.*)|*.*'
    $dlg.CheckFileExists = $true
    try {
        if ($imgBox.Text) {
            $d = Split-Path -Parent $imgBox.Text
            if ($d -and (Test-Path -LiteralPath $d)) { $dlg.InitialDirectory = $d }
        } elseif ($PSScriptRoot) {
            $dlg.InitialDirectory = $PSScriptRoot
        }
    } catch { }
    if ($dlg.ShowDialog($form) -eq [Windows.Forms.DialogResult]::OK) {
        $imgBox.Text = $dlg.FileName
        Write-Log "已选择镜像: $($dlg.FileName)"
    }
})

$btnRefresh.Add_Click({
    Update-DiskList
})

$btnCancel.Add_Click({ $form.Close() })

$btnFlash.Add_Click({
    try {
        $path = $imgBox.Text.Trim().Trim('"')
        if (-not $path -or -not (Test-Path -LiteralPath $path -PathType Leaf)) {
            [void][Windows.Forms.MessageBox]::Show($form, '请选择存在的镜像文件（.img 或 .img.zst）。', '缺少镜像', [Windows.Forms.MessageBoxButtons]::OK, [Windows.Forms.MessageBoxIcon]::Warning)
            return
        }
        if ($diskCombo.SelectedIndex -lt 0 -or $diskCombo.SelectedIndex -ge $script:Disks.Count) {
            [void][Windows.Forms.MessageBox]::Show($form, '请选择目标 USB 磁盘；若列表为空请插入 U 盘后点击刷新。', '缺少目标磁盘', [Windows.Forms.MessageBoxButtons]::OK, [Windows.Forms.MessageBoxIcon]::Warning)
            return
        }
        if (-not $chkConfirm.Checked) {
            [void][Windows.Forms.MessageBox]::Show($form, '请先勾选“我已确认……”以确认会清空 U 盘全部数据。', '需要确认', [Windows.Forms.MessageBoxButtons]::OK, [Windows.Forms.MessageBoxIcon]::Warning)
            return
        }
        $d = $script:Disks[$diskCombo.SelectedIndex]
        $msg = "将清空以下 U 盘并写入镜像：`r`n`r`n磁盘 $($d.Number)：$($d.FriendlyName)`r`n容量：$(Format-Size $d.Size)`r`n镜像：$([IO.Path]::GetFileName($path))`r`n`r`nU 盘原有数据将永久丢失且无法恢复。确认继续？"
        $ans = [Windows.Forms.MessageBox]::Show($form, $msg, '最后确认', [Windows.Forms.MessageBoxButtons]::YesNo, [Windows.Forms.MessageBoxIcon]::Warning, [Windows.Forms.MessageBoxDefaultButton]::Button2)
        if ($ans -ne [Windows.Forms.DialogResult]::Yes) { return }

        $btnFlash.Enabled = $false
        $btnBrowse.Enabled = $false
        $btnRefresh.Enabled = $false
        $diskCombo.Enabled = $false
        $chkConfirm.Enabled = $false
        $chkVerify.Enabled = $false
        $progress.Value = 0
        $logBox.Clear()
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            Invoke-UsbFlash -Number ([int]$d.Number) -Path $path -SelectedDisk $d -DoVerify ([bool]$chkVerify.Checked)
            $sw.Stop()
            $status.Text = ("全部完成，用时 {0:N0} 秒" -f $sw.Elapsed.TotalSeconds)
            Write-Log ("全部完成（总耗时 {0:N0} 秒）" -f $sw.Elapsed.TotalSeconds)
            [void][Windows.Forms.MessageBox]::Show($form, "烧录完成！`r`n`r`n请安全拔出 U 盘，插到 E11 的蓝色 USB-A 口上电测试。`r`n`r`n（U 盘已在 Windows 中设为脱机，避免弹出格式化提示）", '完成', [Windows.Forms.MessageBoxButtons]::OK, [Windows.Forms.MessageBoxIcon]::Information)
        } catch {
            $sw.Stop()
            $status.Text = '失败：' + $_.Exception.Message
            Write-Log ('错误: ' + $_.Exception.Message)
            [void][Windows.Forms.MessageBox]::Show($form, "烧录失败：`r`n`r`n$($_.Exception.Message)`r`n`r`n可重新插入 U 盘后重试；如仍失败请查看窗口内日志。", '失败', [Windows.Forms.MessageBoxButtons]::OK, [Windows.Forms.MessageBoxIcon]::Error)
        } finally {
            $btnFlash.Enabled = $true
            $btnBrowse.Enabled = $true
            $btnRefresh.Enabled = $true
            $diskCombo.Enabled = $true
            $chkConfirm.Enabled = $true
            $chkVerify.Enabled = $true
            $chkConfirm.Checked = $false
            Update-DiskList
        }
    } catch {
        [void][Windows.Forms.MessageBox]::Show($form, "发生错误：$($_.Exception.Message)", '错误', [Windows.Forms.MessageBoxButtons]::OK, [Windows.Forms.MessageBoxIcon]::Error)
    }
})

if ($ImagePath) {
    $imgBox.Text = $ImagePath
} else {
    $defaultImg = Join-Path $PSScriptRoot 'e11-ubuntu-usb.img.zst'
    if (Test-Path -LiteralPath $defaultImg -PathType Leaf) { $imgBox.Text = $defaultImg }
}

Update-DiskList
Write-Log '工具已就绪：选择镜像 → 选择 USB 磁盘 → 勾选确认 → 开始格式化并写入。'
Write-Log '提示：镜像必须是“U盘整盘镜像”（如 e11-ubuntu-usb.img.zst），不是 eMMC 刷机用的 from32mb 镜像。'
[void]$form.ShowDialog()
