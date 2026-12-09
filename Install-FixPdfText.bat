@echo off & setlocal & set "SELF=%~f0" & powershell -NoProfile -ExecutionPolicy Bypass -Command "$c = [System.IO.File]::ReadAllText($env:SELF); Invoke-Expression ($c.Substring($c.IndexOf('# === PS_START ==='))) " & echo. & pause & exit /b
# === PS_START ===
# Self-contained interactive installer & configurator for FixCopyTextFromPDF.
# Double-click this single file on any Windows PC to check status, install,
# create the Windows shortcut, assign the global hotkey, and verify it works.

$ErrorActionPreference = 'Stop'

$AppName    = 'FixCopyTextFromPDF'
$InstallDir = Join-Path $env:LOCALAPPDATA $AppName
$BatPath    = Join-Path $InstallDir 'FixPdfText.bat'
$Ps1Path    = Join-Path $InstallDir 'FixPdfText.ps1'

$DesktopDir   = [Environment]::GetFolderPath('Desktop')
$StartMenuDir = [Environment]::GetFolderPath('Programs')
$DefaultShortcutName = 'FixPdfText.lnk'
$DefaultHotkey       = 'Ctrl+Shift+V'

# Embedded payloads (byte-for-byte identical to FixPdfText.ps1 and FixPdfText.bat)
$Ps1Base64 = @'
cGFyYW0oW3N3aXRjaF0kVGVzdCkNCg0KIyBSZWFkcyBjbGlwYm9hcmQgdGV4dCwgcmVtb3ZlcyBoYXJkIGxpbmUgYnJlYWtzIGZyb20gUERGIGNvcHksIHdyaXRlcyBpdCBiYWNrLg0KIyBLZWVwIHRoaXMgZmlsZSBBU0NJSTogV2luZG93cyBQb3dlclNoZWxsIDUuMSBtaXNyZWFkcyBVVEYtOCB3aXRob3V0IGEgQk9NLg0KDQokcmF3ID0gaWYgKCRUZXN0KSB7IFtDb25zb2xlXTo6SW4uUmVhZFRvRW5kKCkgfSBlbHNlIHsgR2V0LUNsaXBib2FyZCAtUmF3IH0NCmlmIChbc3RyaW5nXTo6SXNOdWxsT3JXaGl0ZVNwYWNlKCRyYXcpKSB7IGV4aXQgfQ0KDQokbGluZXMgPSBAKCgkcmF3IC1zcGxpdCAiXHI/XG4iKSB8IEZvckVhY2gtT2JqZWN0IHsgJF8uVHJpbSgpIH0pDQoNCiMgV3JhcCB3aWR0aDogOTB0aCBwZXJjZW50aWxlIG9mIGxpbmUgbGVuZ3Rocywgc28gb25lIHN0cmF5IGxvbmcgbGluZSBjYW4ndCBza2V3IGl0Lg0KJGxlbmd0aHMgPSBAKCRsaW5lcyB8IFdoZXJlLU9iamVjdCB7ICRfIH0gfCBGb3JFYWNoLU9iamVjdCB7ICRfLkxlbmd0aCB9IHwgU29ydC1PYmplY3QpDQokd2lkdGggPSAkbGVuZ3Roc1tbaW50XVttYXRoXTo6Rmxvb3IoKCRsZW5ndGhzLkNvdW50IC0gMSkgKiAwLjkpXQ0KDQojIFBERiBmb250cyBhcmUgcHJvcG9ydGlvbmFsLCBzbyBjaGFyYWN0ZXIgY291bnRzIG9ubHkgYXBwcm94aW1hdGUgcGh5c2ljYWwgd2lkdGguDQojIFJhaXNlIHRoaXMgdG8gZ2V0IGZld2VyIGZhbHNlIHBhcmFncmFwaCBicmVha3MsIGxvd2VyIGl0IHRvIGNhdGNoIG1vcmUgcmVhbCBvbmVzLg0KJHNsYWNrID0gW21hdGhdOjpDZWlsaW5nKCR3aWR0aCAqIDAuMDUpDQoNCiMgQnVpbHQgZnJvbSBjaGFyYWN0ZXIgY29kZXMgc28gdGhpcyBmaWxlIHN0YXlzIEFTQ0lJOiBQb3dlclNoZWxsIHRyZWF0cyBjdXJseSBxdW90ZXMNCiMgYXMgcmVhbCBxdW90ZXMsIHNvIGEgbGl0ZXJhbCBvbmUgaW5zaWRlIGEgc3RyaW5nIGJyZWFrcyBwYXJzaW5nLg0KJGJ1bGxldHMgPSAtam9pbiBbY2hhcltdXSgweDIwMjIsIDB4MjAyMywgMHgyNUU2LCAweDI1QUEsIDB4MjVDRikNCiRjbG9zaW5nUXVvdGVzID0gLWpvaW4gW2NoYXJbXV0oMHgyMDFELCAweDIwMTkpDQokbGlzdEl0ZW0gPSAnXig/OlsnICsgJGJ1bGxldHMgKyAnKi1dXHN8XCg/XGR7MSwzfVsuKV1ccyknDQokc2VudGVuY2VFbmQgPSAnWy4hPzpdWyInJycgKyAkY2xvc2luZ1F1b3RlcyArICcpXF1dPyQnDQoNCiRzcGVsbGVyID0gJG51bGwNCg0KIyBVc2VzIHRoZSBzcGVsbCBjaGVja2VyIGJ1aWx0IGludG8gV1BGLiBMb2FkZWQgb25seSB3aGVuIGEgaHlwaGVuIG5lZWRzIGRlY2lkaW5nICh+MnMpLg0KZnVuY3Rpb24gVGVzdC1Jc1dvcmQoW3N0cmluZ10kd29yZCkgew0KICAgIGlmICgkbnVsbCAtZXEgJHNjcmlwdDpzcGVsbGVyKSB7DQogICAgICAgIHRyeSB7DQogICAgICAgICAgICBBZGQtVHlwZSAtQXNzZW1ibHlOYW1lIFByZXNlbnRhdGlvbkZyYW1ld29yaw0KICAgICAgICAgICAgJHRiID0gTmV3LU9iamVjdCBTeXN0ZW0uV2luZG93cy5Db250cm9scy5UZXh0Qm94DQogICAgICAgICAgICAkdGIuTGFuZ3VhZ2UgPSBbU3lzdGVtLldpbmRvd3MuTWFya3VwLlhtbExhbmd1YWdlXTo6R2V0TGFuZ3VhZ2UoJ2VuLVVTJykNCiAgICAgICAgICAgIFtTeXN0ZW0uV2luZG93cy5Db250cm9scy5TcGVsbENoZWNrXTo6U2V0SXNFbmFibGVkKCR0YiwgJHRydWUpDQogICAgICAgICAgICAkdGIuVGV4dCA9ICd4cXpqd2snICAgIyBwcm9iZTogV1BGIHJldHVybnMgLTEgZm9yIGFsbCB3b3JkcyBpZiBubyBkaWN0aW9uYXJ5IGlzIGluc3RhbGxlZA0KICAgICAgICAgICAgJHNjcmlwdDpzcGVsbGVyID0gaWYgKCR0Yi5HZXROZXh0U3BlbGxpbmdFcnJvckNoYXJhY3RlckluZGV4KDAsIFtTeXN0ZW0uV2luZG93cy5Eb2N1bWVudHMuTG9naWNhbERpcmVjdGlvbl06OkZvcndhcmQpIC1nZSAwKSB7ICR0YiB9IGVsc2UgeyAkZmFsc2UgfQ0KICAgICAgICB9IGNhdGNoIHsgJHNjcmlwdDpzcGVsbGVyID0gJGZhbHNlIH0NCiAgICB9DQogICAgaWYgKCRzY3JpcHQ6c3BlbGxlciAtaXMgW2Jvb2xdKSB7IHJldHVybiAkZmFsc2UgfSAgICMgbm8gc3BlbGxlcjoga2VlcCB0aGUgaHlwaGVuLCB3aGljaCBsb3NlcyBub3RoaW5nDQogICAgJHNjcmlwdDpzcGVsbGVyLlRleHQgPSAkd29yZA0KICAgIHJldHVybiAkc2NyaXB0OnNwZWxsZXIuR2V0TmV4dFNwZWxsaW5nRXJyb3JDaGFyYWN0ZXJJbmRleCgwLCBbU3lzdGVtLldpbmRvd3MuRG9jdW1lbnRzLkxvZ2ljYWxEaXJlY3Rpb25dOjpGb3J3YXJkKSAtbHQgMA0KfQ0KDQpmdW5jdGlvbiBUZXN0LVBhcmFncmFwaEVuZChbc3RyaW5nXSRsaW5lLCBbc3RyaW5nXSRuZXh0KSB7DQogICAgaWYgKCRuZXh0IC1tYXRjaCAkbGlzdEl0ZW0pIHsgcmV0dXJuICR0cnVlIH0NCiAgICBpZiAoJG5leHQgLWNtYXRjaCAnXlxwe0xsfScpIHsgcmV0dXJuICRmYWxzZSB9ICAgIyBsb3dlcmNhc2Ugc3RhcnQgY29udGludWVzIHRoZSBzZW50ZW5jZQ0KICAgIGlmICgkbGluZSAtbWF0Y2ggJy0kJyAtb3IgJGxpbmUgLW1hdGNoICdbLDtdJCcpIHsgcmV0dXJuICRmYWxzZSB9DQoNCiAgICAjIFdvdWxkIHRoZSBuZXh0IGxpbmUncyBmaXJzdCB3b3JkIGhhdmUgZml0IGhlcmU/IElmIHNvLCB0aGUgYnJlYWsgd2FzIGRlbGliZXJhdGUuDQogICAgJG5leHRXb3JkID0gKCRuZXh0IC1zcGxpdCAnXHMnLCAyKVswXS5MZW5ndGgNCiAgICAkd29yZFdvdWxkRml0ID0gKCRsaW5lLkxlbmd0aCArIDEgKyAkbmV4dFdvcmQgKyAkc2xhY2spIC1sZSAkd2lkdGgNCiAgICBpZiAoLW5vdCAkd29yZFdvdWxkRml0KSB7IHJldHVybiAkZmFsc2UgfQ0KDQogICAgaWYgKCRsaW5lIC1tYXRjaCAkc2VudGVuY2VFbmQpIHsgcmV0dXJuICR0cnVlIH0NCiAgICByZXR1cm4gJGxpbmUuTGVuZ3RoIC1sdCAwLjYgKiAkd2lkdGggICAjIHNob3J0IHdpdGggbm8gcHVuY3R1YXRpb246IGEgaGVhZGluZw0KfQ0KDQpmdW5jdGlvbiBKb2luLUxpbmVzKFtzdHJpbmddJGN1ciwgW3N0cmluZ10kbmV4dCkgew0KICAgIGlmICgkY3VyIC1ub3RtYXRjaCAnKFxwe0x9KyktJCcpIHsgcmV0dXJuICIkY3VyICRuZXh0IiB9DQogICAgJGhlYWQgPSAkTWF0Y2hlc1sxXQ0KICAgIGlmICgkbmV4dCAtY21hdGNoICdeXHB7TGx9KycgLWFuZCAoVGVzdC1Jc1dvcmQgKCRoZWFkICsgJE1hdGNoZXNbMF0pKSkgew0KICAgICAgICByZXR1cm4gJGN1ci5TdWJzdHJpbmcoMCwgJGN1ci5MZW5ndGggLSAxKSArICRuZXh0ICAgIyBjb2YtICsgZmVlID0gY29mZmVlDQogICAgfQ0KICAgIHJldHVybiAkY3VyICsgJG5leHQgICAjIHdlbGwtICsga25vd24gPSB3ZWxsLWtub3duDQp9DQoNCiMgVGhlIGhvdGtleSBtYXkgc3RpbGwgYmUgaGVsZCBkb3duLiBBIEN0cmwrViBzZW50IG5vdyB3b3VsZCBtZXJnZSB3aXRoIGl0IGFuZCBjb3VsZA0KIyByZS10cmlnZ2VyIHRoZSBzaG9ydGN1dCwgc28gd2FpdCBmb3IgcmVsZWFzZSBhbmQgc2tpcCB0aGUgcGFzdGUgaWYgdGhhdCBuZXZlciBjb21lcy4NCmZ1bmN0aW9uIEludm9rZS1QYXN0ZSB7DQogICAgQWRkLVR5cGUgLU5hbWVzcGFjZSBXaW4zMiAtTmFtZSBLZXlib2FyZCAtTWVtYmVyRGVmaW5pdGlvbiBAJw0KW0RsbEltcG9ydCgidXNlcjMyLmRsbCIpXSBwdWJsaWMgc3RhdGljIGV4dGVybiBzaG9ydCBHZXRBc3luY0tleVN0YXRlKGludCBrZXkpOw0KW0RsbEltcG9ydCgidXNlcjMyLmRsbCIpXSBwdWJsaWMgc3RhdGljIGV4dGVybiB2b2lkIGtleWJkX2V2ZW50KGJ5dGUga2V5LCBieXRlIHNjYW4sIHVpbnQgZmxhZ3MsIFVJbnRQdHIgZXh0cmEpOw0KJ0ANCiAgICAka2V5cyA9IDB4MTAsIDB4MTEsIDB4MTIsIDB4NUIsIDB4NUMsIDB4NTYgICAjIFNoaWZ0LCBDdHJsLCBBbHQsIGJvdGggV2luIGtleXMsIFYNCiAgICAkZGVhZGxpbmUgPSAoR2V0LURhdGUpLkFkZFNlY29uZHMoNSkNCiAgICB3aGlsZSAoJGtleXMgfCBXaGVyZS1PYmplY3QgeyBbV2luMzIuS2V5Ym9hcmRdOjpHZXRBc3luY0tleVN0YXRlKCRfKSAtYmFuZCAweDgwMDAgfSkgew0KICAgICAgICBpZiAoKEdldC1EYXRlKSAtZ3QgJGRlYWRsaW5lKSB7IHJldHVybiB9DQogICAgICAgIFN0YXJ0LVNsZWVwIC1NaWxsaXNlY29uZHMgMjANCiAgICB9DQogICAgIyBOb3QgU2VuZEtleXM6IGl0IGtlZXBzIGl0cyBvd24ga2V5Ym9hcmQgc3RhdGUgYW5kIGRyb3BwZWQgdGhlIHBhc3RlIGFmdGVyIGEgbG9uZyBob2xkLg0KICAgIFtXaW4zMi5LZXlib2FyZF06OmtleWJkX2V2ZW50KDB4MTEsIDAsIDAsIFtVSW50UHRyXTo6WmVybykgICAjIEN0cmwgZG93bg0KICAgIFtXaW4zMi5LZXlib2FyZF06OmtleWJkX2V2ZW50KDB4NTYsIDAsIDAsIFtVSW50UHRyXTo6WmVybykgICAjIFYgZG93bg0KICAgIFtXaW4zMi5LZXlib2FyZF06OmtleWJkX2V2ZW50KDB4NTYsIDAsIDIsIFtVSW50UHRyXTo6WmVybykgICAjIFYgdXANCiAgICBbV2luMzIuS2V5Ym9hcmRdOjprZXliZF9ldmVudCgweDExLCAwLCAyLCBbVUludFB0cl06Olplcm8pICAgIyBDdHJsIHVwDQp9DQoNCiRwYXJhZ3JhcGhzID0gTmV3LU9iamVjdCBTeXN0ZW0uQ29sbGVjdGlvbnMuR2VuZXJpYy5MaXN0W3N0cmluZ10NCiRjdXIgPSAnJw0KZm9yICgkaSA9IDA7ICRpIC1sdCAkbGluZXMuQ291bnQ7ICRpKyspIHsNCiAgICAkbGluZSA9ICRsaW5lc1skaV0NCiAgICBpZiAoJGxpbmUgLWVxICcnKSB7ICAgIyBibGFuayBsaW5lID0gcmVhbCBwYXJhZ3JhcGggYnJlYWsNCiAgICAgICAgaWYgKCRjdXIpIHsgJHBhcmFncmFwaHMuQWRkKCRjdXIpOyAkY3VyID0gJycgfQ0KICAgICAgICBjb250aW51ZQ0KICAgIH0NCiAgICAkY3VyID0gaWYgKCRjdXIpIHsgSm9pbi1MaW5lcyAkY3VyICRsaW5lIH0gZWxzZSB7ICRsaW5lIH0NCg0KICAgICRuZXh0ID0gaWYgKCRpICsgMSAtbHQgJGxpbmVzLkNvdW50KSB7ICRsaW5lc1skaSArIDFdIH0gZWxzZSB7ICcnIH0NCiAgICBpZiAoJG5leHQgLWFuZCAoVGVzdC1QYXJhZ3JhcGhFbmQgJGxpbmUgJG5leHQpKSB7ICRwYXJhZ3JhcGhzLkFkZCgkY3VyKTsgJGN1ciA9ICcnIH0NCn0NCmlmICgkY3VyKSB7ICRwYXJhZ3JhcGhzLkFkZCgkY3VyKSB9DQoNCiRyZXN1bHQgPSAkcGFyYWdyYXBocyAtam9pbiAiYHJgbiINCmlmICgkVGVzdCkgeyAkcmVzdWx0IH0gZWxzZSB7DQogICAgU2V0LUNsaXBib2FyZCAtVmFsdWUgJHJlc3VsdA0KICAgIEludm9rZS1QYXN0ZQ0KICAgIFtTeXN0ZW0uTWVkaWEuU3lzdGVtU291bmRzXTo6QXN0ZXJpc2suUGxheSgpDQogICAgU3RhcnQtU2xlZXAgLU1pbGxpc2Vjb25kcyA0MDANCn0NCg==
'@

$BatBase64 = @'
QGVjaG8gb2ZmDQpwb3dlcnNoZWxsIC1Ob1Byb2ZpbGUgLVNUQSAtV2luZG93U3R5bGUgSGlkZGVuIC1FeGVjdXRpb25Qb2xpY3kgQnlwYXNzIC1GaWxlICIlfmRwMEZpeFBkZlRleHQucHMxIg0K
'@

$Ps1Bytes = [Convert]::FromBase64String(($Ps1Base64 -replace '\s',''))
$BatBytes = [Convert]::FromBase64String(($BatBase64 -replace '\s',''))

function Get-BytesSha256([byte[]]$Bytes) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([BitConverter]::ToString($sha.ComputeHash($Bytes)) -replace '-', '')
    } finally {
        $sha.Dispose()
    }
}

$ExpectedPs1Hash = Get-BytesSha256 $Ps1Bytes
$ExpectedBatHash = Get-BytesSha256 $BatBytes

function Find-ExistingShortcuts {
    $sh = New-Object -ComObject WScript.Shell
    $searchRoots = @(
        $DesktopDir,
        [Environment]::GetFolderPath('CommonDesktopDirectory'),
        [Environment]::GetFolderPath('StartMenu'),
        [Environment]::GetFolderPath('CommonStartMenu')
    ) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique

    $found = @()
    foreach ($root in $searchRoots) {
        Get-ChildItem -Path $root -Recurse -Filter '*.lnk' -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $lnk = $sh.CreateShortcut($_.FullName)
                $matchesTarget = ($lnk.TargetPath -like '*FixPdfText.bat*') -or ($lnk.Arguments -like '*FixPdfText.ps1*')
                $matchesName   = ($_.Name -like '*FixPdf*' -or $_.Name -like '*PastefromPDF*')
                if ($matchesTarget -or $matchesName) {
                    $found += [PSCustomObject]@{
                        ShortcutPath = $_.FullName
                        Location     = if ($_.FullName.StartsWith($DesktopDir, [System.StringComparison]::OrdinalIgnoreCase)) { 'Desktop' }
                                       elseif ($_.FullName.StartsWith($StartMenuDir, [System.StringComparison]::OrdinalIgnoreCase)) { 'Start Menu' }
                                       else { 'System/Public' }
                        TargetPath   = $lnk.TargetPath
                        TargetExists = [bool]($lnk.TargetPath -and (Test-Path $lnk.TargetPath))
                        Hotkey       = if ($lnk.Hotkey) { $lnk.Hotkey } else { '(none)' }
                    }
                }
            } catch {}
        }
    }
    return $found
}

function Get-InstallStatus {
    $ps1Exists = Test-Path $Ps1Path
    $batExists = Test-Path $BatPath
    $filesOk   = $false
    $filesState = 'Not installed'

    if ($ps1Exists -and $batExists) {
        $curPs1Hash = Get-BytesSha256 ([System.IO.File]::ReadAllBytes($Ps1Path))
        $curBatHash = Get-BytesSha256 ([System.IO.File]::ReadAllBytes($BatPath))
        if ($curPs1Hash -eq $ExpectedPs1Hash -and $curBatHash -eq $ExpectedBatHash) {
            $filesOk = $true
            $filesState = 'Installed (up to date)'
        } else {
            $filesState = 'Installed (outdated / modified)'
        }
    } elseif ($ps1Exists -or $batExists) {
        $filesState = 'Incomplete (missing one file)'
    }

    $shortcuts = @(Find-ExistingShortcuts)
    $activeShortcuts = @($shortcuts | Where-Object { $_.TargetExists -and $_.Hotkey -ne '(none)' })

    return [PSCustomObject]@{
        FilesOk         = $filesOk
        FilesState      = $filesState
        Shortcuts       = $shortcuts
        ActiveShortcuts = $activeShortcuts
        IsReady         = ($filesOk -and $activeShortcuts.Count -gt 0)
    }
}

function Show-Status($status) {
    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host '  FixCopyTextFromPDF - Global Setup & Configuration Manager' -ForegroundColor Cyan
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ''
    Write-Host "  Install Folder : $InstallDir"
    $stateColor = if ($status.FilesOk) { 'Green' } elseif ($status.FilesState -eq 'Not installed') { 'Yellow' } else { 'DarkYellow' }
    Write-Host '  App Files      : ' -NoNewline
    Write-Host $status.FilesState -ForegroundColor $stateColor

    if ($status.Shortcuts.Count -eq 0) {
        Write-Host '  Shortcut       : ' -NoNewline
        Write-Host 'None found in Desktop or Start Menu' -ForegroundColor Yellow
    } else {
        foreach ($sc in $status.Shortcuts) {
            $scColor = if ($sc.TargetExists -and $sc.Hotkey -ne '(none)') { 'Green' } else { 'Yellow' }
            Write-Host "  Shortcut ($($sc.Location)): " -NoNewline
            Write-Host "$($sc.ShortcutPath)" -ForegroundColor $scColor
            Write-Host "    -> Target    : $($sc.TargetPath) (Exists: $($sc.TargetExists))"
            Write-Host "    -> Hotkey    : $($sc.Hotkey)" -ForegroundColor $scColor
        }
    }

    Write-Host ''
    if ($status.IsReady) {
        $hk = ($status.ActiveShortcuts | Select-Object -First 1).Hotkey
        Write-Host "  STATUS: Ready to use! Copy from a PDF, then press $hk to paste." -ForegroundColor Green
    } else {
        Write-Host '  STATUS: Setup needed so the global shortcut works anywhere on Windows.' -ForegroundColor Yellow
    }
    Write-Host ''
}

function Install-AppFiles {
    if (-not (Test-Path $InstallDir)) {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    }
    [System.IO.File]::WriteAllBytes($Ps1Path, $Ps1Bytes)
    [System.IO.File]::WriteAllBytes($BatPath, $BatBytes)
    Write-Host "  [OK] Installed FixPdfText.ps1 and FixPdfText.bat to $InstallDir" -ForegroundColor Green
}

function Set-AppShortcut([string]$Folder, [string]$Hotkey, [bool]$RemoveOtherShortcuts) {
    if ($RemoveOtherShortcuts) {
        foreach ($existing in (Find-ExistingShortcuts)) {
            Remove-Item -Path $existing.ShortcutPath -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Removed old shortcut: $($existing.ShortcutPath)" -ForegroundColor DarkGray
        }
    }

    $shortcutPath = Join-Path $Folder $DefaultShortcutName
    $sh = New-Object -ComObject WScript.Shell
    $lnk = $sh.CreateShortcut($shortcutPath)
    $lnk.TargetPath       = $BatPath
    $lnk.WorkingDirectory = $InstallDir
    $lnk.WindowStyle      = 7   # Minimized (batch file also runs PowerShell hidden)
    $lnk.Description      = 'Clean line breaks from copied PDF text and paste'
    $lnk.IconLocation     = 'shell32.dll,260'
    $lnk.Hotkey           = $Hotkey
    $lnk.Save()

    Write-Host "  [OK] Created shortcut : $shortcutPath" -ForegroundColor Green
    Write-Host "  [OK] Assigned hotkey  : $Hotkey" -ForegroundColor Green
}

function Invoke-SelfTest {
    Write-Host ''
    Write-Host '  Running self-test with sample broken PDF text...' -ForegroundColor Cyan
    if (-not (Test-Path $Ps1Path)) {
        Write-Host '  [!] App is not installed yet. Install first (Option 1).' -ForegroundColor Yellow
        return
    }
    $sample = @"
1. Introduction
This is a sample paragraph copied from a PDF document
with artificial line breaks and high-
level hyphenated terms across wrapped lines.

- First bullet item
- Second bullet item
"@
    $output = @($sample | & powershell -NoProfile -STA -ExecutionPolicy Bypass -File $Ps1Path -Test)
    Write-Host '  --- Cleaned Output ---' -ForegroundColor DarkGray
    $output | ForEach-Object { Write-Host "  $_" -ForegroundColor White }
    Write-Host '  ----------------------' -ForegroundColor DarkGray
    $joined = $output -join "`n"
    if ($output.Count -eq 4 -and $output[0] -eq '1. Introduction' -and $joined -match 'copied from a PDF document with artificial line breaks and high-level') {
        Write-Host '  [PASS] Paragraph joining and hyphen handling verified!' -ForegroundColor Green
    } else {
        Write-Host '  [WARN] Unexpected test output.' -ForegroundColor Yellow
    }
}

function Uninstall-App {
    foreach ($existing in (Find-ExistingShortcuts)) {
        Remove-Item -Path $existing.ShortcutPath -Force -ErrorAction SilentlyContinue
        Write-Host "  [OK] Removed shortcut: $($existing.ShortcutPath)" -ForegroundColor Green
    }
    if (Test-Path $InstallDir) {
        Remove-Item -Path $InstallDir -Recurse -Force
        Write-Host "  [OK] Removed folder  : $InstallDir" -ForegroundColor Green
    } else {
        Write-Host '  [i] Install folder was already absent.' -ForegroundColor DarkGray
    }
}

while ($true) {
    $status = Get-InstallStatus
    Show-Status $status

    Write-Host '  Choose an action:'
    Write-Host '    [1] Quick Install / Repair (Start Menu shortcut + Ctrl+Shift+V - keeps Desktop clean)'
    Write-Host '    [2] Custom Install (choose Start Menu vs Desktop, and custom hotkey)'
    Write-Host '    [3] Run Self-Test (verify PDF text cleanup without touching clipboard)'
    Write-Host '    [4] Uninstall (remove installed files and shortcuts)'
    Write-Host '    [Q] Quit'
    Write-Host ''
    $choice = (Read-Host '  Enter choice [1-4, Q]').Trim().ToUpperInvariant()

    switch ($choice) {
        '1' {
            Install-AppFiles
            Set-AppShortcut -Folder $StartMenuDir -Hotkey $DefaultHotkey -RemoveOtherShortcuts $true
            Invoke-SelfTest
        }
        '2' {
            Install-AppFiles
            Write-Host ''
            Write-Host '  Where should the shortcut live? (Windows requires Desktop or Start Menu for hotkeys)'
            Write-Host '    [S] Start Menu Programs (recommended - keeps Desktop clean)'
            Write-Host '    [D] Desktop'
            $locChoice = (Read-Host '  Location [S/D, default S]').Trim().ToUpperInvariant()
            $targetDir = if ($locChoice -eq 'D') { $DesktopDir } else { $StartMenuDir }

            $hkInput = (Read-Host "  Hotkey combo [default: $DefaultHotkey]").Trim()
            $hotkey = if ($hkInput) { $hkInput } else { $DefaultHotkey }

            Set-AppShortcut -Folder $targetDir -Hotkey $hotkey -RemoveOtherShortcuts $true
            Invoke-SelfTest
        }
        '3' {
            Invoke-SelfTest
        }
        '4' {
            $confirm = (Read-Host '  Remove FixCopyTextFromPDF and its shortcuts? [y/N]').Trim().ToUpperInvariant()
            if ($confirm -eq 'Y') {
                Uninstall-App
            }
        }
        'Q' {
            break
        }
        default {
            Write-Host '  Invalid choice.' -ForegroundColor Yellow
        }
    }
    if ($choice -eq 'Q') { break }
}
