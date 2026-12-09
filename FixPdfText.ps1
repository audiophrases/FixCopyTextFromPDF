param([switch]$Test)

# Reads clipboard text, removes hard line breaks from PDF copy, writes it back.
# Keep this file ASCII: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

$raw = if ($Test) { [Console]::In.ReadToEnd() } else { Get-Clipboard -Raw }
if ([string]::IsNullOrWhiteSpace($raw)) { exit }

$lines = @(($raw -split "\r?\n") | ForEach-Object { $_.Trim() })

# Wrap width: 90th percentile of line lengths, so one stray long line can't skew it.
$lengths = @($lines | Where-Object { $_ } | ForEach-Object { $_.Length } | Sort-Object)
$width = $lengths[[int][math]::Floor(($lengths.Count - 1) * 0.9)]

# PDF fonts are proportional, so character counts only approximate physical width.
# Raise this to get fewer false paragraph breaks, lower it to catch more real ones.
$slack = [math]::Ceiling($width * 0.05)

# Built from character codes so this file stays ASCII: PowerShell treats curly quotes
# as real quotes, so a literal one inside a string breaks parsing.
$bullets = -join [char[]](0x2022, 0x2023, 0x25E6, 0x25AA, 0x25CF)
$closingQuotes = -join [char[]](0x201D, 0x2019)
$listItem = '^(?:[' + $bullets + '*-]\s|\(?\d{1,3}[.)]\s)'
$sentenceEnd = '[.!?:]["''' + $closingQuotes + ')\]]?$'

$speller = $null

# Uses the spell checker built into WPF. Loaded only when a hyphen needs deciding (~2s).
function Test-IsWord([string]$word) {
    if ($null -eq $script:speller) {
        try {
            Add-Type -AssemblyName PresentationFramework
            $tb = New-Object System.Windows.Controls.TextBox
            $tb.Language = [System.Windows.Markup.XmlLanguage]::GetLanguage('en-US')
            [System.Windows.Controls.SpellCheck]::SetIsEnabled($tb, $true)
            $tb.Text = 'xqzjwk'   # probe: WPF returns -1 for all words if no dictionary is installed
            $script:speller = if ($tb.GetNextSpellingErrorCharacterIndex(0, [System.Windows.Documents.LogicalDirection]::Forward) -ge 0) { $tb } else { $false }
        } catch { $script:speller = $false }
    }
    if ($script:speller -is [bool]) { return $false }   # no speller: keep the hyphen, which loses nothing
    $script:speller.Text = $word
    return $script:speller.GetNextSpellingErrorCharacterIndex(0, [System.Windows.Documents.LogicalDirection]::Forward) -lt 0
}

function Test-ParagraphEnd([string]$line, [string]$next) {
    if ($next -match $listItem) { return $true }
    if ($next -cmatch '^\p{Ll}') { return $false }   # lowercase start continues the sentence
    if ($line -match '-$' -or $line -match '[,;]$') { return $false }

    # Would the next line's first word have fit here? If so, the break was deliberate.
    $nextWord = ($next -split '\s', 2)[0].Length
    $wordWouldFit = ($line.Length + 1 + $nextWord + $slack) -le $width
    if (-not $wordWouldFit) { return $false }

    if ($line -match $sentenceEnd) { return $true }
    return $line.Length -lt 0.6 * $width   # short with no punctuation: a heading
}

function Join-Lines([string]$cur, [string]$next) {
    if ($cur -notmatch '(\p{L}+)-$') { return "$cur $next" }
    $head = $Matches[1]
    if ($next -cmatch '^\p{Ll}+' -and (Test-IsWord ($head + $Matches[0]))) {
        return $cur.Substring(0, $cur.Length - 1) + $next   # cof- + fee = coffee
    }
    return $cur + $next   # well- + known = well-known
}

# The hotkey may still be held down. A Ctrl+V sent now would merge with it and could
# re-trigger the shortcut, so wait for release and skip the paste if that never comes.
function Invoke-Paste {
    Add-Type -Namespace Win32 -Name Keyboard -MemberDefinition @'
[DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
'@
    $keys = 0x10, 0x11, 0x12, 0x5B, 0x5C, 0x56   # Shift, Ctrl, Alt, both Win keys, V
    $deadline = (Get-Date).AddSeconds(5)
    while ($keys | Where-Object { [Win32.Keyboard]::GetAsyncKeyState($_) -band 0x8000 }) {
        if ((Get-Date) -gt $deadline) { return }
        Start-Sleep -Milliseconds 20
    }
    # Not SendKeys: it keeps its own keyboard state and dropped the paste after a long hold.
    [Win32.Keyboard]::keybd_event(0x11, 0, 0, [UIntPtr]::Zero)   # Ctrl down
    [Win32.Keyboard]::keybd_event(0x56, 0, 0, [UIntPtr]::Zero)   # V down
    [Win32.Keyboard]::keybd_event(0x56, 0, 2, [UIntPtr]::Zero)   # V up
    [Win32.Keyboard]::keybd_event(0x11, 0, 2, [UIntPtr]::Zero)   # Ctrl up
}

$paragraphs = New-Object System.Collections.Generic.List[string]
$cur = ''
for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    if ($line -eq '') {   # blank line = real paragraph break
        if ($cur) { $paragraphs.Add($cur); $cur = '' }
        continue
    }
    $cur = if ($cur) { Join-Lines $cur $line } else { $line }

    $next = if ($i + 1 -lt $lines.Count) { $lines[$i + 1] } else { '' }
    if ($next -and (Test-ParagraphEnd $line $next)) { $paragraphs.Add($cur); $cur = '' }
}
if ($cur) { $paragraphs.Add($cur) }

$result = $paragraphs -join "`r`n"
if ($Test) { $result } else {
    Set-Clipboard -Value $result
    Invoke-Paste
    [System.Media.SystemSounds]::Asterisk.Play()
    Start-Sleep -Milliseconds 400
}
