# App Residual Cleaner

A lightweight, standalone GUI tool written in PowerShell that finds and cleans up leftover files and folders from uninstalled applications.

![Main UI](screenshots/main.png)
*Main window showing detected leftovers*

## Features

- **Smart Scan:** Compares AppData folders against your registry and UWP apps to find files left behind by uninstalled software.
- **Safety First:** Sends files to the Recycle Bin instead of deleting them permanently so you can restore them if needed.
- **Interactive UI:** Check, uncheck, sort, and right-click to open folders or view properties.
- **Customizable:** Add custom folders to scan, add folders to the ignore list, or turn off heuristic scanning.
- **Responsive & Fast:** Scans run in the background so the window never freezes.

![Scanning Dialog](screenshots/scanning-dialog.png)
*Background scanning progress dialog*

## How to Run

1. Download [AppResidualCleaner.ps1](AppResidualCleaner.ps1).
2. Right-click the file and select **Run with PowerShell**, or open PowerShell and run:
   ```powershell
   Set-ExecutionPolicy Bypass -Scope Process -Force
   .\AppResidualCleaner.ps1
   ```
3. The script will automatically ask for Administrator rights to access restricted directories.

## License

This project is licensed under the [Mozilla Public License 2.0](LICENSE).
