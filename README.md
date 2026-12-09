# FixCopyTextFromPDF

A lightweight Windows utility that strips artificial hard line breaks from text copied out of PDFs while preserving real paragraphs, lists, headings, and compound hyphenation, then automatically pastes the cleaned result.

## How It Works

1. **Silent Launcher (`FixPdfText.bat`):**
   Runs `FixPdfText.ps1` via Windows PowerShell with `-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass`:
   - `-STA` (Single-Threaded Apartment) is required for clipboard access and the WPF spellchecker.
   - `-WindowStyle Hidden` prevents a console window from flashing on screen.
   - `%~dp0` resolves `FixPdfText.ps1` relative to the batch file's folder.

2. **Wrap-Width Estimation (`FixPdfText.ps1`):**
   - Reads raw clipboard text (`Get-Clipboard -Raw`), splits on `\r?\n`, and trims whitespace from each line.
   - Estimates the document's line-wrap width (`$width`) using the **90th percentile** of non-empty line lengths so stray long lines do not skew the calculation.
   - Computes a **5% slack buffer** (`$slack = Ceiling($width * 0.05)`) to account for proportional PDF fonts.

3. **Paragraph, List & Heading Detection (`Test-ParagraphEnd`):**
   - **Blank lines** always end the current paragraph.
   - **List items** starting with bullets (`•`, `‣`, `◦`, `▪`, `●`, `*`, `-`) or numbers (`1.`, `1)`, `(1)`) always start a new paragraph.
   - **Continuations:** Lines ending in `-`, `,`, or `;`—or followed by a line starting with a lowercase letter—are always joined.
   - **Deliberate breaks:** Checks whether the next line's first word would have fit on the current line (`line + space + nextWord + slack <= width`). If it would have fit, the break is kept when the line ends with sentence punctuation (`.`, `!`, `?`, `:`, optionally followed by quotes or closing brackets) or is shorter than 60% of `$width` (treated as a heading). Otherwise, the lines are joined.

4. **Smart De-hyphenation (`Join-Lines` & `Test-IsWord`):**
   - When a line ends with `<letters>-` and the next begins with lowercase letters, the script lazily loads Windows' built-in WPF `en-US` spellchecker (`PresentationFramework`, ~2s on first use).
   - If joining without the hyphen produces a valid dictionary word (`cof-` + `fee` -> `coffee`), the hyphen is removed.
   - Otherwise (`well-` + `known` -> `well-known`), the hyphen is kept.

5. **Clipboard Update & Auto-Paste (`Invoke-Paste`):**
   - Writes the joined paragraphs (`CRLF`) back to the clipboard (`Set-Clipboard`).
   - Polls Win32 `GetAsyncKeyState` (`user32.dll`) for up to 5 seconds until `Shift`, `Ctrl`, `Alt`, `Win`, and `V` are released so held shortcut keys do not interfere or re-trigger the hotkey.
   - Sends `Ctrl+V` via Win32 `keybd_event` (avoiding `SendKeys` state issues after long key holds) and plays the Windows **Asterisk** sound.

## Installation & Shortcut

- **Globally installed?** **No.** The app runs locally from `C:\Users\Admin\FixCopyTextFromPDF` and is not added to `PATH`, Registry `App Paths`, Startup, or Scheduled Tasks.
- **Active Shortcut:** `C:\Users\Admin\Desktop\PastefromPDF.lnk` -> targets `C:\Users\Admin\FixCopyTextFromPDF\FixPdfText.bat`.
- **Global Hotkey:** **`Ctrl+Shift+V`** (Windows Explorer listens for shortcut keys assigned to `.lnk` files on the Desktop or in the Start Menu).
- **Git Note:** The originally committed `FixPdfText.bat.lnk` (which pointed to `D:\Admin\FixCopyTextFromPDF\FixPdfText.bat` with `Ctrl+Shift+V`) is currently deleted in the working tree and superseded by the Desktop shortcut above.

### One-File Installer (`Install-FixPdfText.bat`)

`Install-FixPdfText.bat` is a self-contained single-file setup and configuration manager (with `FixPdfText.ps1` and `FixPdfText.bat` embedded inside it). Copy that single file to any Windows PC and double-click it to:

- **Check Status:** Detect whether the app files are installed/up to date in `%LOCALAPPDATA%\FixCopyTextFromPDF` and inspect any existing Desktop or Start Menu shortcuts and hotkeys.
- **Quick Install / Repair (`[1]`):** Extract `FixPdfText.ps1` and `FixPdfText.bat` to `%LOCALAPPDATA%\FixCopyTextFromPDF`, create a Start Menu shortcut (keeping your Desktop clean), assign `Ctrl+Shift+V`, and run a self-test.
- **Custom Install (`[2]`):** Choose between Start Menu or Desktop for the shortcut and set a custom hotkey.
- **Self-Test (`[3]`):** Verify paragraph joining and de-hyphenation via `-Test` without modifying your clipboard.
- **Uninstall (`[4]`):** Remove the installed folder and shortcuts.

## Usage

1. Copy text from a PDF (`Ctrl+C`).
2. Click into your target app and press **`Ctrl+Shift+V`**.
3. Release the keys and wait briefly for the chime—the cleaned text replaces your clipboard and pastes automatically.

### CLI Testing

`FixPdfText.ps1` supports a `-Test` switch that reads from `stdin` and prints to `stdout` without modifying the clipboard or pasting:

```powershell
Get-Content sample.txt -Raw | powershell -NoProfile -STA -File .\FixPdfText.ps1 -Test
```

## Maintenance Notes

- **File Encoding:** Keep `FixPdfText.ps1` saved as **ASCII** (or UTF-8 with BOM); Windows PowerShell 5.1 misreads UTF-8 files without a BOM.
- **Tuning Sensitivity:** Raise `$slack` (line 17 of `FixPdfText.ps1`) to reduce false paragraph breaks, or lower it to catch more real ones.
