# Ensure required assemblies are loaded
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic

# 1. Self-Elevation Check (Spawns a new elevated powershell.exe process if not admin)
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# 2. Hide Console Window immediately (Only runs in the newly spawned elevated process)
if (-not ([System.Management.Automation.PSTypeName]"Console.Window").Type) {
    Add-Type -Name Window -Namespace Console -MemberDefinition '
    [DllImport("Kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, Int32 nCmdShow);
    '
}
$consolePtr = [Console.Window]::GetConsoleWindow()
if ($consolePtr -ne [IntPtr]::Zero) {
    [void][Console.Window]::ShowWindow($consolePtr, 0) # 0 = SW_HIDE
}

# Helper unicode characters (avoids encoding corruption in non-BOM files)
$muChar = "$([char]0x03BC)"

# 3. Folder-to-Application Mapping Database
$AppDatabase = @{
    # Web Browsers
    "Google" = @{ AppName = "Google Chrome / Drive / Earth"; SearchNames = @("Google Chrome", "Google Drive", "Google Earth") }
    "Mozilla" = @{ AppName = "Firefox / Thunderbird"; SearchNames = @("Mozilla Firefox", "Mozilla Thunderbird", "Firefox") }
    "BraveSoftware" = @{ AppName = "Brave Browser"; SearchNames = @("Brave") }
    "Vivaldi" = @{ AppName = "Vivaldi Browser"; SearchNames = @("Vivaldi") }
    "Opera Software" = @{ AppName = "Opera Browser"; SearchNames = @("Opera") }
    
    # Messaging & Collaboration
    "Discord" = @{ AppName = "Discord"; SearchNames = @("Discord") }
    "DiscordCanary" = @{ AppName = "Discord Canary"; SearchNames = @("Discord Canary") }
    "DiscordDevelopment" = @{ AppName = "Discord Development"; SearchNames = @("Discord Development") }
    "Skype" = @{ AppName = "Skype"; SearchNames = @("Skype") }
    "Zoom" = @{ AppName = "Zoom Meetings"; SearchNames = @("Zoom") }
    "WhatsApp" = @{ AppName = "WhatsApp"; SearchNames = @("WhatsApp") }
    "Telegram Desktop" = @{ AppName = "Telegram Desktop"; SearchNames = @("Telegram Desktop", "Telegram") }
    "Slack" = @{ AppName = "Slack"; SearchNames = @("Slack") }
    "Teams" = @{ AppName = "Microsoft Teams"; SearchNames = @("Microsoft Teams") }
    "Viber" = @{ AppName = "Viber"; SearchNames = @("Viber") }
    
    # Development Tools
    "Code" = @{ AppName = "Visual Studio Code"; SearchNames = @("Visual Studio Code", "VS Code") }
    "GitHub" = @{ AppName = "GitHub Desktop"; SearchNames = @("GitHub Desktop") }
    "Git" = @{ AppName = "Git for Windows"; SearchNames = @("Git") }
    "Python" = @{ AppName = "Python Installer"; SearchNames = @("Python") }
    "Docker" = @{ AppName = "Docker Desktop"; SearchNames = @("Docker") }
    "Nodejs" = @{ AppName = "Node.js"; SearchNames = @("Node.js") }
    "JetBrains" = @{ AppName = "JetBrains IDEs / Toolbox"; SearchNames = @("JetBrains", "IntelliJ", "PyCharm", "WebStorm", "CLion", "Rider", "DataGrip") }
    "Unity" = @{ AppName = "Unity Hub / Editor"; SearchNames = @("Unity Hub", "Unity") }
    "UnityHub" = @{ AppName = "Unity Hub"; SearchNames = @("Unity Hub") }
    "AndroidOpenSourceProject" = @{ AppName = "Android Studio"; SearchNames = @("Android Studio") }
    "Sublime Text 3" = @{ AppName = "Sublime Text 3"; SearchNames = @("Sublime Text") }
    "Sublime Text" = @{ AppName = "Sublime Text"; SearchNames = @("Sublime Text") }
    
    # Gaming Clients & Games
    "Steam" = @{ AppName = "Steam"; SearchNames = @("Steam") }
    "Epic Games" = @{ AppName = "Epic Games Launcher"; SearchNames = @("Epic Games Launcher") }
    "Battle.net" = @{ AppName = "Blizzard Battle.net"; SearchNames = @("Battle.net") }
    "Origin" = @{ AppName = "EA Origin Client"; SearchNames = @("Origin") }
    "Riot Games" = @{ AppName = "Riot Client & Games"; SearchNames = @("Riot Client", "League of Legends", "VALORANT") }
    "Ubisoft" = @{ AppName = "Ubisoft Connect"; SearchNames = @("Ubisoft Connect", "Ubisoft Game Launcher") }
    "GOG Galaxy" = @{ AppName = "GOG Galaxy Client"; SearchNames = @("GOG Galaxy") }
    "Itch" = @{ AppName = "Itch.io App"; SearchNames = @("Itch") }
    
    # Multimedia & Creation
    "Spotify" = @{ AppName = "Spotify"; SearchNames = @("Spotify") }
    "Adobe" = @{ AppName = "Adobe Creative Cloud & Apps"; SearchNames = @("Adobe Acrobat", "Adobe Photoshop", "Adobe Creative Cloud", "Adobe Illustrator", "Adobe Premiere") }
    "VLC" = @{ AppName = "VLC Media Player"; SearchNames = @("VLC media player", "VLC") }
    "OBS-Studio" = @{ AppName = "OBS Studio"; SearchNames = @("OBS Studio") }
    "Audacity" = @{ AppName = "Audacity"; SearchNames = @("Audacity") }
    "GIMP 2" = @{ AppName = "GIMP"; SearchNames = @("GIMP") }
    "Blender Foundation" = @{ AppName = "Blender"; SearchNames = @("Blender") }
    "DaVinciResolve" = @{ AppName = "DaVinci Resolve"; SearchNames = @("DaVinci Resolve", "Blackmagic Design") }
    "HandBrake" = @{ AppName = "HandBrake"; SearchNames = @("HandBrake") }
    "Plex" = @{ AppName = "Plex Media Server / Player"; SearchNames = @("Plex") }
    "iTunes" = @{ AppName = "iTunes"; SearchNames = @("iTunes") }
    
    # Cloud Storage & Utilities
    "Dropbox" = @{ AppName = "Dropbox"; SearchNames = @("Dropbox") }
    "GoogleDrive" = @{ AppName = "Google Drive"; SearchNames = @("Google Drive") }
    "Nextcloud" = @{ AppName = "Nextcloud Client"; SearchNames = @("Nextcloud") }
    "WinRAR" = @{ AppName = "WinRAR"; SearchNames = @("WinRAR") }
    "7-Zip" = @{ AppName = "7-Zip"; SearchNames = @("7-Zip") }
    "qBittorrent" = @{ AppName = "qBittorrent"; SearchNames = @("qBittorrent") }
    "uTorrent" = @{ AppName = "uTorrent"; SearchNames = @("uTorrent") }
    "$($muChar)Torrent" = @{ AppName = "uTorrent"; SearchNames = @("uTorrent") }
    "BitTorrent" = @{ AppName = "BitTorrent"; SearchNames = @("BitTorrent") }
    "FileZilla" = @{ AppName = "FileZilla Client"; SearchNames = @("FileZilla Client") }
    "AnyDesk" = @{ AppName = "AnyDesk"; SearchNames = @("AnyDesk") }
    "TeamViewer" = @{ AppName = "TeamViewer"; SearchNames = @("TeamViewer") }
    "CCleaner" = @{ AppName = "CCleaner"; SearchNames = @("CCleaner") }
    "WinSCP" = @{ AppName = "WinSCP"; SearchNames = @("WinSCP") }
    "PuTTY" = @{ AppName = "PuTTY"; SearchNames = @("PuTTY") }
    "Rufus" = @{ AppName = "Rufus"; SearchNames = @("Rufus") }
    "Evernote" = @{ AppName = "Evernote"; SearchNames = @("Evernote") }
    "Notion" = @{ AppName = "Notion"; SearchNames = @("Notion") }
    "Grammarly" = @{ AppName = "Grammarly Desktop"; SearchNames = @("Grammarly") }
    
    # System Ignored Items (Skip immediately)
    "Microsoft" = @{ AppName = "Microsoft Windows & Office"; IsSystem = $true }
    "Packages" = @{ AppName = "Windows AppX Packages"; IsSystem = $true }
    "Temp" = @{ AppName = "Temporary Directory"; IsSystem = $true }
    "MicrosoftEdge" = @{ AppName = "Microsoft Edge"; IsSystem = $true }
    "Windows" = @{ AppName = "Windows System Files"; IsSystem = $true }
    "VirtualStore" = @{ AppName = "Virtual Store"; IsSystem = $true }
    "History" = @{ AppName = "Internet History"; IsSystem = $true }
    "System32" = @{ AppName = "System32"; IsSystem = $true }
    "WindowsPowerShell" = @{ AppName = "PowerShell System"; IsSystem = $true }
    "Comms" = @{ AppName = "Windows Communications"; IsSystem = $true }
}

# 4. Initialize Windows visual style settings
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

# Create main Form
$form = New-Object System.Windows.Forms.Form
$form.Text = "App Residual Cleaner v1.0"
$form.Size = New-Object System.Drawing.Size(900, 600)
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::Sizable
$form.MaximizeBox = $true
$form.MinimizeBox = $true

# Setup system UI font (propagates to child controls unless overridden)
$sysFont = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Regular)
$form.Font = $sysFont

# ----------------- MENU STRIP -----------------
$menuStrip = New-Object System.Windows.Forms.MenuStrip

$fileMenu = New-Object System.Windows.Forms.ToolStripMenuItem("&File")
$scanMenuItem = New-Object System.Windows.Forms.ToolStripMenuItem("&Scan", $null)
$scanMenuItem.ShortcutKeys = [System.Windows.Forms.Keys]::Control -bor [System.Windows.Forms.Keys]::R

$prefsMenuItem = New-Object System.Windows.Forms.ToolStripMenuItem("&Preferences...", $null)
$prefsMenuItem.ShortcutKeys = [System.Windows.Forms.Keys]::Control -bor [System.Windows.Forms.Keys]::P

$exitMenuItem = New-Object System.Windows.Forms.ToolStripMenuItem("E&xit", $null)

$fileMenu.DropDownItems.Add($scanMenuItem) | Out-Null
$fileMenu.DropDownItems.Add($prefsMenuItem) | Out-Null
$fileMenu.DropDownItems.Add($exitMenuItem) | Out-Null

$actionMenu = New-Object System.Windows.Forms.ToolStripMenuItem("&Action")
$cleanMenuItem = New-Object System.Windows.Forms.ToolStripMenuItem("&Clean Selected", $null)
$cleanMenuItem.ShortcutKeys = [System.Windows.Forms.Keys]::Delete
$cleanMenuItem.Enabled = $false
$actionMenu.DropDownItems.Add($cleanMenuItem) | Out-Null

$helpMenu = New-Object System.Windows.Forms.ToolStripMenuItem("&Help")
$aboutMenuItem = New-Object System.Windows.Forms.ToolStripMenuItem("&About", $null)
$helpMenu.DropDownItems.Add($aboutMenuItem) | Out-Null

$menuStrip.Items.Add($fileMenu) | Out-Null
$menuStrip.Items.Add($actionMenu) | Out-Null
$menuStrip.Items.Add($helpMenu) | Out-Null
$form.MainMenuStrip = $menuStrip

# ----------------- TOOLBAR PANEL -----------------
$controlPanel = New-Object System.Windows.Forms.Panel
$controlPanel.Height = 40
$controlPanel.Dock = [System.Windows.Forms.DockStyle]::Top

$scanButton = New-Object System.Windows.Forms.Button
$scanButton.Text = "Scan"
$scanButton.Location = New-Object System.Drawing.Point(10, 8)
$scanButton.Size = New-Object System.Drawing.Size(75, 25)
$controlPanel.Controls.Add($scanButton)

$cleanButton = New-Object System.Windows.Forms.Button
$cleanButton.Text = "Clean Selected"
$cleanButton.Location = New-Object System.Drawing.Point(90, 8)
$cleanButton.Size = New-Object System.Drawing.Size(110, 25)
$cleanButton.Enabled = $false
$controlPanel.Controls.Add($cleanButton)

$selectAllCheckbox = New-Object System.Windows.Forms.CheckBox
$selectAllCheckbox.Text = "Select All"
$selectAllCheckbox.Location = New-Object System.Drawing.Point(215, 8)
$selectAllCheckbox.Size = New-Object System.Drawing.Size(100, 25)
$selectAllCheckbox.Checked = $true
$controlPanel.Controls.Add($selectAllCheckbox)

# ----------------- STATUS STRIP -----------------
$statusStrip = New-Object System.Windows.Forms.StatusStrip
$statusLabel = New-Object System.Windows.Forms.ToolStripStatusLabel
$statusLabel.Text = "Ready"
$statusLabel.Spring = $true
$statusLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$statusStrip.Items.Add($statusLabel) | Out-Null

# ----------------- DATA GRID FOLDER VIEW -----------------
$dataGridView = New-Object System.Windows.Forms.DataGridView
$dataGridView.Dock = [System.Windows.Forms.DockStyle]::Fill
$dataGridView.BackgroundColor = [System.Drawing.Color]::FromKnownColor([System.Drawing.KnownColor]::Window)
$dataGridView.ForeColor = [System.Drawing.Color]::FromKnownColor([System.Drawing.KnownColor]::WindowText)
$dataGridView.GridColor = [System.Drawing.Color]::FromKnownColor([System.Drawing.KnownColor]::ControlLight)
$dataGridView.RowHeadersVisible = $false
$dataGridView.AllowUserToAddRows = $false
$dataGridView.AllowUserToDeleteRows = $false
$dataGridView.SelectionMode = [System.Windows.Forms.DataGridViewSelectionMode]::FullRowSelect
$dataGridView.BorderStyle = [System.Windows.Forms.BorderStyle]::None
$dataGridView.ColumnHeadersHeightSizeMode = [System.Windows.Forms.DataGridViewColumnHeadersHeightSizeMode]::AutoSize

# Build Folder Grid Columns
$colCheck = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
$colCheck.Name = "Select"
$colCheck.HeaderText = "Select"
$colCheck.Width = 50
$colCheck.TrueValue = $true
$colCheck.FalseValue = $false
$dataGridView.Columns.Add($colCheck) | Out-Null

$colName = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colName.Name = "FolderName"
$colName.HeaderText = "Folder Name"
$colName.Width = 180
$colName.ReadOnly = $true
$dataGridView.Columns.Add($colName) | Out-Null

$colPath = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colPath.Name = "Path"
$colPath.HeaderText = "Path"
$colPath.Width = 420
$colPath.ReadOnly = $true
$dataGridView.Columns.Add($colPath) | Out-Null

$colSize = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colSize.Name = "Size"
$colSize.HeaderText = "Size (MB)"
$colSize.Width = 85
$colSize.ReadOnly = $true
$colSize.ValueType = [System.Double]
$dataGridView.Columns.Add($colSize) | Out-Null

# Custom sorting handler to prevent unhandled type conversion exceptions during column header click
$dataGridView.Add_SortCompare({
    param($sender, $e)
    if ($e.Column.Name -eq "Size") {
        $val1 = 0.0
        $val2 = 0.0
        if ($e.CellValue1 -ne $null) {
            [double]::TryParse($e.CellValue1.ToString(), [ref]$val1) | Out-Null
        }
        if ($e.CellValue2 -ne $null) {
            [double]::TryParse($e.CellValue2.ToString(), [ref]$val2) | Out-Null
        }
        $e.SortResult = $val1.CompareTo($val2)
        $e.Handled = $true
    }
})

$colConf = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colConf.Name = "Confidence"
$colConf.HeaderText = "Confidence"
$colConf.Width = 140
$colConf.ReadOnly = $true
$dataGridView.Columns.Add($colConf) | Out-Null

# Double-click handler to open the path in Explorer
$dataGridView.Add_CellDoubleClick({
    param($sender, $e)
    if ($e.RowIndex -ge 0) {
        $path = $dataGridView.Rows[$e.RowIndex].Cells["Path"].Value
        if (Test-Path $path) {
            Start-Process "explorer.exe" -ArgumentList "`"$path`""
        } else {
            [System.Windows.Forms.MessageBox]::Show("The folder no longer exists or cannot be found.`nPath: $path", "Folder Not Found", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
        }
    }
})
# Context Menu setup for DataGridView rows
$contextMenu = New-Object System.Windows.Forms.ContextMenuStrip

$ctxOpen = New-Object System.Windows.Forms.ToolStripMenuItem("Open in Explorer")
$ctxProps = New-Object System.Windows.Forms.ToolStripMenuItem("Properties")
$ctxSep1 = New-Object System.Windows.Forms.ToolStripSeparator
$ctxRecycle = New-Object System.Windows.Forms.ToolStripMenuItem("Move to Recycle Bin")
$ctxDelete = New-Object System.Windows.Forms.ToolStripMenuItem("Delete Permanently")

$contextMenu.Items.AddRange(@($ctxOpen, $ctxProps, $ctxSep1, $ctxRecycle, $ctxDelete))

# Handle row selection on right-click to show context menu
$dataGridView.Add_CellMouseClick({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Right -and $e.RowIndex -ge 0) {
        $dataGridView.ClearSelection()
        $dataGridView.Rows[$e.RowIndex].Selected = $true
        $dataGridView.CurrentCell = $dataGridView.Rows[$e.RowIndex].Cells[$e.ColumnIndex]
        
        # Show context menu at screen mouse position
        $mousePos = [System.Windows.Forms.Cursor]::Position
        $contextMenu.Show($mousePos)
    }
})

# Context Menu Event Handlers
$ctxOpen.Add_Click({
    if ($dataGridView.SelectedRows.Count -gt 0) {
        $path = $dataGridView.SelectedRows[0].Cells["Path"].Value
        if (Test-Path $path) { Start-Process "explorer.exe" -ArgumentList "`"$path`"" }
    }
})

$ctxProps.Add_Click({
    if ($dataGridView.SelectedRows.Count -gt 0) {
        $path = $dataGridView.SelectedRows[0].Cells["Path"].Value
        if (Test-Path $path) {
            $shell = New-Object -ComObject Shell.Application
            $folder = $shell.Namespace((Split-Path $path -Parent))
            $item = $folder.ParseName((Split-Path $path -Leaf))
            if ($item) { $item.InvokeVerb("Properties") }
        }
    }
})

$ctxRecycle.Add_Click({
    if ($dataGridView.SelectedRows.Count -gt 0) {
        $row = $dataGridView.SelectedRows[0]
        $path = $row.Cells["Path"].Value
        if (Test-Path $path) {
            $msg = "Move '$path' to the Recycle Bin?"
            if ([System.Windows.Forms.MessageBox]::Show($msg, "Confirm", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question) -eq [System.Windows.Forms.DialogResult]::Yes) {
                try {
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($path, 'OnlyErrorDialogs', 'SendToRecycleBin')
                    $dataGridView.Rows.Remove($row)
                    
                    # Also clean up from internal results
                    $match = $null
                    foreach ($res in $syncHash["ScanResults"]) {
                        if ($res.Path -eq $path) { $match = $res; break }
                    }
                    if ($match) { $syncHash["ScanResults"].Remove($match) }
                } catch {
                    [System.Windows.Forms.MessageBox]::Show("Failed to recycle item: $($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
                }
            }
        }
    }
})

$ctxDelete.Add_Click({
    if ($dataGridView.SelectedRows.Count -gt 0) {
        $row = $dataGridView.SelectedRows[0]
        $path = $row.Cells["Path"].Value
        if (Test-Path $path) {
            $msg = "PERMANENTLY delete '$path'? This cannot be undone."
            if ([System.Windows.Forms.MessageBox]::Show($msg, "Confirm", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning) -eq [System.Windows.Forms.DialogResult]::Yes) {
                try {
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($path, 'OnlyErrorDialogs', 'DeletePermanently')
                    $dataGridView.Rows.Remove($row)
                    
                    # Also clean up from internal results
                    $match = $null
                    foreach ($res in $syncHash["ScanResults"]) {
                        if ($res.Path -eq $path) { $match = $res; break }
                    }
                    if ($match) { $syncHash["ScanResults"].Remove($match) }
                } catch {
                    [System.Windows.Forms.MessageBox]::Show("Failed to delete item: $($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error)
                }
            }
        }
    }
})



# ----------------- BACKGROUND RUNSPACE LOGIC & SHARED STATE -----------------
# Setup synchronized Hashtable. Settings are stored flattened at the root level of $syncHash to avoid internal copy bugs on nested hashes.
$syncHash = [hashtable]::Synchronized(@{})
$syncHash["Form"] = $form
$syncHash["AppDatabase"] = $AppDatabase

$syncHash["ScanResults"] = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
$syncHash["FoldersToClean"] = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))

$syncHash["CurrentPowerShell"] = $null
$syncHash["QuitApp"] = $false

# Preferences Store (Flattened directly into $syncHash root keys to prevent temporary wrapper copies)
$syncHash["ScanLocalAppData"] = $true
$syncHash["ScanRoamingAppData"] = $true
$syncHash["ScanLocalLow"] = $true
$syncHash["UseHeuristics"] = $true
$syncHash["SendToRecycleBin"] = $true
$syncHash["PromptBeforeClean"] = $true
$syncHash["IgnoredFolders"] = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList -ArgumentList @("Microsoft", "Windows", "Packages", "Temp", "MicrosoftEdge", "VirtualStore", "History", "System32", "WindowsPowerShell", "Comms")))
$syncHash["CustomLocations"] = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))

# Set scan roots
$syncHash["LocalAppData"] = $env:LocalAppData
$syncHash["AppData"] = $env:AppData
$syncHash["LocalLow"] = "$env:USERPROFILE\AppData\LocalLow"

# Initialize Runspace
$runspace = [runspacefactory]::CreateRunspace()
$runspace.Open()
$runspace.SessionStateProxy.SetVariable("syncHash", $syncHash)
$syncHash["Runspace"] = $runspace

# Cleanup on form closing
$form.Add_FormClosing({
    if ($syncHash["CurrentPowerShell"]) {
        try {
            $syncHash["CurrentPowerShell"].Stop()
            $syncHash["CurrentPowerShell"].Dispose()
        } catch {}
    }
    if ($syncHash["Runspace"]) {
        $syncHash["Runspace"].Close()
        $syncHash["Runspace"].Dispose()
    }
})


# ----------------- MODAL PROGRESS DIALOG WINDOW FUNCTION -----------------
function Show-ProgressDialog ($titleText, $actionText, $scriptBlock, $onCompleteDelegate) {
    $dialog = New-Object System.Windows.Forms.Form
    $dialog.Text = $titleText
    $dialog.Size = New-Object System.Drawing.Size(550, 400)
    $dialog.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterParent
    $dialog.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $dialog.MaximizeBox = $false
    $dialog.MinimizeBox = $false
    $dialog.Font = $sysFont
    
    # Label for current action
    $actionLabel = New-Object System.Windows.Forms.Label
    $actionLabel.Text = "$actionText..."
    $actionLabel.Location = New-Object System.Drawing.Point(15, 15)
    $actionLabel.Size = New-Object System.Drawing.Size(505, 20)
    $dialog.Controls.Add($actionLabel)
    
    # Progress Bar
    $pBar = New-Object System.Windows.Forms.ProgressBar
    $pBar.Location = New-Object System.Drawing.Point(15, 40)
    $pBar.Size = New-Object System.Drawing.Size(505, 23)
    $pBar.Style = [System.Windows.Forms.ProgressBarStyle]::Continuous
    $dialog.Controls.Add($pBar)
    
    # Stats Group Box
    $statsGroupBox = New-Object System.Windows.Forms.GroupBox
    $statsGroupBox.Text = "Status & Estimation"
    $statsGroupBox.Location = New-Object System.Drawing.Point(15, 75)
    $statsGroupBox.Size = New-Object System.Drawing.Size(505, 85)
    
    $lblProcessed = New-Object System.Windows.Forms.Label
    $lblProcessed.Text = "Items processed: 0 / 0"
    $lblProcessed.Location = New-Object System.Drawing.Point(15, 25)
    $lblProcessed.Size = New-Object System.Drawing.Size(220, 20)
    $statsGroupBox.Controls.Add($lblProcessed)
    
    $lblLeft = New-Object System.Windows.Forms.Label
    $lblLeft.Text = "Items remaining: 0"
    $lblLeft.Location = New-Object System.Drawing.Point(15, 50)
    $lblLeft.Size = New-Object System.Drawing.Size(220, 20)
    $statsGroupBox.Controls.Add($lblLeft)
    
    $lblElapsed = New-Object System.Windows.Forms.Label
    $lblElapsed.Text = "Time elapsed: 00:00"
    $lblElapsed.Location = New-Object System.Drawing.Point(260, 25)
    $lblElapsed.Size = New-Object System.Drawing.Size(220, 20)
    $statsGroupBox.Controls.Add($lblElapsed)
    
    $lblRemaining = New-Object System.Windows.Forms.Label
    $lblRemaining.Text = "Time remaining: Calculating..."
    $lblRemaining.Location = New-Object System.Drawing.Point(260, 50)
    $lblRemaining.Size = New-Object System.Drawing.Size(220, 20)
    $statsGroupBox.Controls.Add($lblRemaining)
    
    $dialog.Controls.Add($statsGroupBox)
    
    # Real-time Log Box
    $logBox = New-Object System.Windows.Forms.TextBox
    $logBox.Multiline = $true
    $logBox.ReadOnly = $true
    $logBox.ScrollBars = [System.Windows.Forms.ScrollBars]::Vertical
    $logBox.Location = New-Object System.Drawing.Point(15, 175)
    $logBox.Size = New-Object System.Drawing.Size(505, 135)
    $logBox.BackColor = [System.Drawing.Color]::FromKnownColor([System.Drawing.KnownColor]::Window)
    $logBox.Font = New-Object System.Drawing.Font("Consolas", 8.5)
    $dialog.Controls.Add($logBox)
    
    # Cancel Button
    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = "Cancel"
    $btnCancel.Location = New-Object System.Drawing.Point(445, 325)
    $btnCancel.Size = New-Object System.Drawing.Size(75, 25)
    $dialog.Controls.Add($btnCancel)
    
    # Local State Sync (Synchronized table)
    $localSync = [hashtable]::Synchronized(@{})
    $localSync["Cancelled"] = $false
    $localSync["Paused"] = $false
    $localSync["Done"] = $false
    
    # --- Form Delegates ---
    $dialogUpdate = [Action[int, int, int, string, string]] {
        param($percent, $processed, $total, $elapsedStr, $remainingStr)
        $pBar.Value = $percent
        $lblProcessed.Text = "Items processed: $processed / $total"
        $lblLeft.Text = "Items remaining: $($total - $processed)"
        $lblElapsed.Text = "Time elapsed: $elapsedStr"
        $lblRemaining.Text = "Time remaining: $remainingStr"
    }
    
    $dialogLog = [Action[string]] {
        param($msg)
        $logBox.AppendText("$msg`r`n")
        $actionLabel.Text = "$($actionText): $msg"
    }
    
    $dialogClose = [Action] {
        $dialog.Close()
    }
    
    # Trigger cancellation via Close prompt
    $btnCancel.Add_Click({
        $dialog.Close()
    })
    
    # Form Closing Prompt Logic
    $dialog.Add_FormClosing({
        param($sender, $e)
        
        # If the background thread is done and calling close, allow normal exit
        if ([bool]$localSync["Done"]) {
            return
        }
        
        # Intercept close, pause background thread
        $e.Cancel = $true
        $localSync["Paused"] = $true
        
        $logBox.AppendText("[*] Close requested. Pausing operation...`r`n")
        
        # Ask user for next step (Yes = Stop & Show, No = Stop & Quit, Cancel = Resume)
        $result = [System.Windows.Forms.MessageBox]::Show(
            $dialog,
            "An operation is currently in progress.`n`n- Click 'Yes' to stop and view the results collected so far.`n- Click 'No' to stop and quit the application immediately.`n- Click 'Cancel' to resume the operation.",
            "Operation In Progress",
            [System.Windows.Forms.MessageBoxButtons]::YesNoCancel,
            [System.Windows.Forms.MessageBoxIcon]::Question
        )
        
        if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
            $localSync["Cancelled"] = $true
            $localSync["Paused"] = $false
            $localSync["Done"] = $true
            $dialog.Close()
        }
        elseif ($result -eq [System.Windows.Forms.DialogResult]::No) {
            $localSync["Cancelled"] = $true
            $localSync["Paused"] = $false
            $syncHash["QuitApp"] = $true
            $localSync["Done"] = $true
            $dialog.Close()
        }
        else {
            # Resume
            $localSync["Paused"] = $false
            $logBox.AppendText("[*] Resuming operation...`r`n")
        }
    })
    
    # Save handles in global sync hash
    $syncHash["LocalSync"] = $localSync
    $syncHash["DialogUpdate"] = $dialogUpdate
    $syncHash["DialogLog"] = $dialogLog
    $syncHash["DialogClose"] = $dialogClose
    
    # Run Background Script Block
    $ps = [powershell]::Create()
    $ps.Runspace = $syncHash["Runspace"]
    $syncHash["CurrentPowerShell"] = $ps
    [void]$ps.AddScript($scriptBlock).BeginInvoke()
    
    # Show Dialog Modal Loop (blocks input to parent)
    $dialog.ShowDialog($form) | Out-Null
    
    # Execute complete callback (if not quitting app)
    if (-not [bool]$syncHash["QuitApp"]) {
        $onCompleteDelegate.Invoke()
    }
}


# ----------------- TABBED PREFERENCES DIALOG BUILDER -----------------
function Show-PreferencesDialog {
    $prefForm = New-Object System.Windows.Forms.Form
    $prefForm.Text = "Preferences"
    $prefForm.Size = New-Object System.Drawing.Size(420, 360)
    $prefForm.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterParent
    $prefForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $prefForm.MaximizeBox = $false
    $prefForm.MinimizeBox = $false
    $prefForm.Font = $sysFont
    
    # Tab Control setup
    $tabControlSettings = New-Object System.Windows.Forms.TabControl
    $tabControlSettings.Location = New-Object System.Drawing.Point(10, 10)
    $tabControlSettings.Size = New-Object System.Drawing.Size(385, 250)
    
    # ---------------- TAB 1: SCANNING ----------------
    $tabScan = New-Object System.Windows.Forms.TabPage
    $tabScan.Text = "Scanning"
    $tabScan.UseVisualStyleBackColor = $true
    
    $groupLoc = New-Object System.Windows.Forms.GroupBox
    $groupLoc.Text = "Scan Locations"
    $groupLoc.Location = New-Object System.Drawing.Point(15, 10)
    $groupLoc.Size = New-Object System.Drawing.Size(350, 105)
    
    $chkLocal = New-Object System.Windows.Forms.CheckBox
    $chkLocal.Text = "Scan LocalAppData ($env:LocalAppData)"
    $chkLocal.Checked = [bool]$syncHash["ScanLocalAppData"]
    $chkLocal.Location = New-Object System.Drawing.Point(15, 20)
    $chkLocal.Size = New-Object System.Drawing.Size(320, 20)
    $groupLoc.Controls.Add($chkLocal)
    
    $chkRoaming = New-Object System.Windows.Forms.CheckBox
    $chkRoaming.Text = "Scan Roaming AppData ($env:AppData)"
    $chkRoaming.Checked = [bool]$syncHash["ScanRoamingAppData"]
    $chkRoaming.Location = New-Object System.Drawing.Point(15, 45)
    $chkRoaming.Size = New-Object System.Drawing.Size(320, 20)
    $groupLoc.Controls.Add($chkRoaming)
    
    $chkLow = New-Object System.Windows.Forms.CheckBox
    $chkLow.Text = "Scan LocalLow AppData"
    $chkLow.Checked = [bool]$syncHash["ScanLocalLow"]
    $chkLow.Location = New-Object System.Drawing.Point(15, 70)
    $chkLow.Size = New-Object System.Drawing.Size(320, 20)
    $groupLoc.Controls.Add($chkLow)
    
    $tabScan.Controls.Add($groupLoc)
    
    $groupEngine = New-Object System.Windows.Forms.GroupBox
    $groupEngine.Text = "Engine Settings"
    $groupEngine.Location = New-Object System.Drawing.Point(15, 125)
    $groupEngine.Size = New-Object System.Drawing.Size(350, 65)
    
    $chkHeuristics = New-Object System.Windows.Forms.CheckBox
    $chkHeuristics.Text = "Heuristically check unrecognized folder names"
    $chkHeuristics.Checked = [bool]$syncHash["UseHeuristics"]
    $chkHeuristics.Location = New-Object System.Drawing.Point(15, 25)
    $chkHeuristics.Size = New-Object System.Drawing.Size(320, 20)
    $groupEngine.Controls.Add($chkHeuristics)
    
    $tabScan.Controls.Add($groupEngine)
    $tabControlSettings.TabPages.Add($tabScan)
    
    # ---------------- TAB 2: SAFETY & CLEANUP ----------------
    $tabClean = New-Object System.Windows.Forms.TabPage
    $tabClean.Text = "Safety & Cleanup"
    $tabClean.UseVisualStyleBackColor = $true
    
    $groupSafety = New-Object System.Windows.Forms.GroupBox
    $groupSafety.Text = "Safety Controls"
    $groupSafety.Location = New-Object System.Drawing.Point(15, 15)
    $groupSafety.Size = New-Object System.Drawing.Size(350, 90)
    
    $chkRecycle = New-Object System.Windows.Forms.CheckBox
    $chkRecycle.Text = "Send folders to Recycle Bin (safety fallback)"
    $chkRecycle.Checked = [bool]$syncHash["SendToRecycleBin"]
    $chkRecycle.Location = New-Object System.Drawing.Point(15, 25)
    $chkRecycle.Size = New-Object System.Drawing.Size(320, 20)
    $groupSafety.Controls.Add($chkRecycle)
    
    $chkPrompt = New-Object System.Windows.Forms.CheckBox
    $chkPrompt.Text = "Prompt for confirmation before cleaning leftovers"
    $chkPrompt.Checked = [bool]$syncHash["PromptBeforeClean"]
    $chkPrompt.Location = New-Object System.Drawing.Point(15, 50)
    $chkPrompt.Size = New-Object System.Drawing.Size(320, 20)
    $groupSafety.Controls.Add($chkPrompt)
    
    $tabClean.Controls.Add($groupSafety)
    $tabControlSettings.TabPages.Add($tabClean)
    
    # ---------------- TAB 3: IGNORED FOLDERS ----------------
    $tabIgnore = New-Object System.Windows.Forms.TabPage
    $tabIgnore.Text = "Ignored Folders"
    $tabIgnore.UseVisualStyleBackColor = $true
    
    $lblIgnoreDesc = New-Object System.Windows.Forms.Label
    $lblIgnoreDesc.Text = "Folders matching these names are skipped during scanning:"
    $lblIgnoreDesc.Location = New-Object System.Drawing.Point(15, 10)
    $lblIgnoreDesc.Size = New-Object System.Drawing.Size(350, 20)
    $tabIgnore.Controls.Add($lblIgnoreDesc)
    
    $listIgnore = New-Object System.Windows.Forms.ListBox
    $listIgnore.Location = New-Object System.Drawing.Point(15, 30)
    $listIgnore.Size = New-Object System.Drawing.Size(240, 130)
    foreach ($item in $syncHash["IgnoredFolders"]) {
        $listIgnore.Items.Add($item) | Out-Null
    }
    $tabIgnore.Controls.Add($listIgnore)
    
    $txtIgnore = New-Object System.Windows.Forms.TextBox
    $txtIgnore.Location = New-Object System.Drawing.Point(15, 175)
    $txtIgnore.Size = New-Object System.Drawing.Size(160, 20)
    $tabIgnore.Controls.Add($txtIgnore)
    
    $btnAddIgnore = New-Object System.Windows.Forms.Button
    $btnAddIgnore.Text = "Add"
    $btnAddIgnore.Location = New-Object System.Drawing.Point(185, 174)
    $btnAddIgnore.Size = New-Object System.Drawing.Size(70, 23)
    $tabIgnore.Controls.Add($btnAddIgnore)
    
    $btnRemIgnore = New-Object System.Windows.Forms.Button
    $btnRemIgnore.Text = "Remove"
    $btnRemIgnore.Location = New-Object System.Drawing.Point(265, 30)
    $btnRemIgnore.Size = New-Object System.Drawing.Size(100, 25)
    $tabIgnore.Controls.Add($btnRemIgnore)
    
    # Event Handlers for Skip List Box
    $btnAddIgnore.Add_Click({
        $newVal = $txtIgnore.Text.Trim()
        if ($newVal -ne "" -and -not $listIgnore.Items.Contains($newVal)) {
            $listIgnore.Items.Add($newVal) | Out-Null
            $txtIgnore.Clear()
        }
    })
    
    $btnRemIgnore.Add_Click({
        $selectedIdx = $listIgnore.SelectedIndex
        if ($selectedIdx -ge 0) {
            $listIgnore.Items.RemoveAt($selectedIdx)
        }
    })
    
    $tabControlSettings.TabPages.Add($tabIgnore)
    
    # ---------------- TAB 4: CUSTOM LOCATIONS ----------------
    $tabCustom = New-Object System.Windows.Forms.TabPage
    $tabCustom.Text = "Custom Locations"
    $tabCustom.UseVisualStyleBackColor = $true
    
    $lblCustomDesc = New-Object System.Windows.Forms.Label
    $lblCustomDesc.Text = "Add additional root folders to scan for leftovers:"
    $lblCustomDesc.Location = New-Object System.Drawing.Point(15, 10)
    $lblCustomDesc.Size = New-Object System.Drawing.Size(350, 20)
    $tabCustom.Controls.Add($lblCustomDesc)
    
    $listCustom = New-Object System.Windows.Forms.ListBox
    $listCustom.Location = New-Object System.Drawing.Point(15, 30)
    $listCustom.Size = New-Object System.Drawing.Size(240, 130)
    foreach ($item in $syncHash["CustomLocations"]) {
        $listCustom.Items.Add($item) | Out-Null
    }
    $tabCustom.Controls.Add($listCustom)
    
    $btnAddCustom = New-Object System.Windows.Forms.Button
    $btnAddCustom.Text = "Add Folder..."
    $btnAddCustom.Location = New-Object System.Drawing.Point(15, 174)
    $btnAddCustom.Size = New-Object System.Drawing.Size(100, 25)
    $tabCustom.Controls.Add($btnAddCustom)
    
    $btnRemCustom = New-Object System.Windows.Forms.Button
    $btnRemCustom.Text = "Remove"
    $btnRemCustom.Location = New-Object System.Drawing.Point(265, 30)
    $btnRemCustom.Size = New-Object System.Drawing.Size(100, 25)
    $tabCustom.Controls.Add($btnRemCustom)
    
    # Event Handlers for Custom Locations List Box
    $btnAddCustom.Add_Click({
        $folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
        $folderBrowser.Description = "Select a root folder to scan for application leftovers"
        if ($folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $newPath = $folderBrowser.SelectedPath
            if (-not $listCustom.Items.Contains($newPath)) {
                $listCustom.Items.Add($newPath) | Out-Null
            }
        }
    })
    
    $btnRemCustom.Add_Click({
        $selectedIdx = $listCustom.SelectedIndex
        if ($selectedIdx -ge 0) {
            $listCustom.Items.RemoveAt($selectedIdx)
        }
    })
    
    $tabControlSettings.TabPages.Add($tabCustom)
    $prefForm.Controls.Add($tabControlSettings)
    
    # OK and Cancel Bottom Controls
    $btnOK = New-Object System.Windows.Forms.Button
    $btnOK.Text = "OK"
    $btnOK.Location = New-Object System.Drawing.Point(235, 275)
    $btnOK.Size = New-Object System.Drawing.Size(75, 25)
    $prefForm.Controls.Add($btnOK)
    
    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = "Cancel"
    $btnCancel.Location = New-Object System.Drawing.Point(320, 275)
    $btnCancel.Size = New-Object System.Drawing.Size(75, 25)
    $prefForm.Controls.Add($btnCancel)
    
    # Bottom Buttons Action Triggers
    $btnOK.Add_Click({
        $syncHash["ScanLocalAppData"] = [bool]$chkLocal.Checked
        $syncHash["ScanRoamingAppData"] = [bool]$chkRoaming.Checked
        $syncHash["ScanLocalLow"] = [bool]$chkLow.Checked
        $syncHash["UseHeuristics"] = [bool]$chkHeuristics.Checked
        $syncHash["SendToRecycleBin"] = [bool]$chkRecycle.Checked
        $syncHash["PromptBeforeClean"] = [bool]$chkPrompt.Checked
        
        $syncHash["IgnoredFolders"].Clear()
        foreach ($item in $listIgnore.Items) {
            [void]$syncHash["IgnoredFolders"].Add($item)
        }
        
        $syncHash["CustomLocations"].Clear()
        foreach ($item in $listCustom.Items) {
            [void]$syncHash["CustomLocations"].Add($item)
        }
        
        $prefForm.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $prefForm.Close()
    })
    
    $btnCancel.Add_Click({
        $prefForm.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
        $prefForm.Close()
    })
    
    $prefForm.ShowDialog($form) | Out-Null
}


# ----------------- BACKGROUND SCRIPT BLOCKS -----------------

# ScriptBlock 1: Folder Scan Logic
$scanScript = {
    $syncHash["Form"].Invoke($syncHash["DialogLog"], "Caching installed applications from registry...")
    $installedApps = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    
    # Registry search
    $regPaths = @(
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($path in $regPaths) {
        $parent = Split-Path $path
        if (Test-Path $parent) {
            $keys = Get-ItemProperty $path -ErrorAction SilentlyContinue
            foreach ($key in $keys) {
                if ($key.DisplayName) {
                    [void]$installedApps.Add($key.DisplayName.Trim())
                }
            }
        }
    }
    
    # AppX/UWP search
    $appxPackages = Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue
    foreach ($pkg in $appxPackages) {
        if ($pkg.Name) {
            [void]$installedApps.Add($pkg.Name.Trim())
        }
    }
    
    # 1. Collect AppData folders to scan according to user preferences
    $foldersToProcess = @()
    $scanDirs = @()
    if ([bool]$syncHash["ScanLocalAppData"] -and (Test-Path $syncHash["LocalAppData"])) { $scanDirs += $syncHash["LocalAppData"] }
    if ([bool]$syncHash["ScanRoamingAppData"] -and (Test-Path $syncHash["AppData"])) { $scanDirs += $syncHash["AppData"] }
    if ([bool]$syncHash["ScanLocalLow"] -and (Test-Path $syncHash["LocalLow"])) { $scanDirs += $syncHash["LocalLow"] }
    
    foreach ($customDir in $syncHash["CustomLocations"]) {
        if (Test-Path $customDir) { $scanDirs += $customDir }
    }
    
    foreach ($dir in $scanDirs) {
        try {
            $subDirs = [System.IO.Directory]::GetDirectories($dir)
            foreach ($sub in $subDirs) {
                $foldersToProcess += [PSCustomObject]@{
                    Path = $sub
                    Name = [System.IO.Path]::GetFileName($sub)
                }
            }
        } catch {}
    }
    
    $totalItems = $foldersToProcess.Count
    $syncHash["ScanResults"].Clear()
    
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $currentIndex = 0
    
    # Helper recursive size function (respects cancellation immediately)
    function Get-FolderSizeRecursive ($dirInfo) {
        if ([bool]$syncHash["LocalSync"]["Cancelled"]) { return 0 }
        $size = 0
        try {
            foreach ($file in $dirInfo.EnumerateFiles()) {
                if ([bool]$syncHash["LocalSync"]["Cancelled"]) { return 0 }
                $size += $file.Length
            }
        } catch {}
        try {
            foreach ($subDir in $dirInfo.EnumerateDirectories()) {
                if ([bool]$syncHash["LocalSync"]["Cancelled"]) { return 0 }
                $size += Get-FolderSizeRecursive $subDir
            }
        } catch {}
        return $size
    }
    
    # Analyze folders
    foreach ($folder in $foldersToProcess) {
        # Check paused state
        while ([bool]$syncHash["LocalSync"]["Paused"]) {
            Start-Sleep -Milliseconds 100
        }
        
        # Check cancelled state
        if ([bool]$syncHash["LocalSync"]["Cancelled"]) {
            break
        }
        
        $currentIndex++
        $percent = [int](($currentIndex / $totalItems) * 100)
        
        $folderName = $folder.Name
        $folderPath = $folder.Path
        
        # Calculate time estimation
        $elapsed = $stopwatch.Elapsed
        $elapsedStr = [string]::Format("{0:00}:{1:00}", $elapsed.Minutes, $elapsed.Seconds)
        
        $remainingStr = "Calculating..."
        if ($currentIndex -gt 3) {
            $avgSecsPerItem = $elapsed.TotalSeconds / $currentIndex
            $remainingSecs = $avgSecsPerItem * ($totalItems - $currentIndex)
            $remMinutes = [int]($remainingSecs / 60)
            $remSeconds = [int]($remainingSecs % 60)
            $remainingStr = [string]::Format("{0:00}:{1:00}", $remMinutes, $remSeconds)
        }
        
        $syncHash["Form"].Invoke($syncHash["DialogUpdate"], $percent, $currentIndex, $totalItems, $elapsedStr, $remainingStr)
        $syncHash["Form"].Invoke($syncHash["DialogLog"], "Scanning: " + $folderPath)
        
        # Check ignored/system lists
        $dbMatch = $syncHash["AppDatabase"][$folderName]
        if ($dbMatch -and $dbMatch.IsSystem) {
            continue
        }
        if ($syncHash["IgnoredFolders"].Contains($folderName)) {
            continue
        }
        
        $isResidual = $false
        $confidence = "Medium (Unrecognized)"
        
        if ($dbMatch) {
            $installed = $false
            foreach ($searchName in $dbMatch.SearchNames) {
                foreach ($app in $installedApps) {
                    if ($app -match [regex]::Escape($searchName)) {
                        $installed = $true
                        break
                    }
                }
                if ($installed) { break }
            }
            
            if (-not $installed) {
                $isResidual = $true
                $confidence = "High (App Uninstalled)"
            }
        } else {
            # Skip heuristics check on unrecognized folders if disabled in options
            if (-not [bool]$syncHash["UseHeuristics"]) {
                continue
            }
            
            # Heuristic match
            $heuristicMatch = $false
            foreach ($app in $installedApps) {
                if ($app -match [regex]::Escape($folderName) -or $folderName -match [regex]::Escape($app)) {
                    $heuristicMatch = $true
                    break
                }
            }
            
            if (-not $heuristicMatch) {
                $isResidual = $true
                $confidence = "Medium (Unrecognized)"
            }
        }
        
        if ($isResidual) {
            try {
                $dirInfo = New-Object System.IO.DirectoryInfo($folderPath)
                $sizeBytes = Get-FolderSizeRecursive $dirInfo
                $sizeMB = [Math]::Round($sizeBytes / 1MB, 2)
            } catch {
                $sizeMB = 0.0
            }
            
            if (-not [bool]$syncHash["LocalSync"]["Cancelled"]) {
                $resultObj = [PSCustomObject]@{
                    FolderName = $folderName
                    Path = $folderPath
                    Size = $sizeMB
                    Confidence = $confidence
                }
                [void]$syncHash["ScanResults"].Add($resultObj)
                $syncHash["Form"].Invoke($syncHash["DialogLog"], "  [!] Leftover folder detected: $folderName ($sizeMB MB)")
            }
        }
    }
    
    $syncHash["LocalSync"]["Done"] = $true
    $syncHash["Form"].Invoke($syncHash["DialogClose"])
}

# ScriptBlock 2: Clean Folders Logic
$cleanScript = {
    $folders = $syncHash["FoldersToClean"]
    $totalItems = $folders.Count
    
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $currentIndex = 0
    $successCount = 0
    $deletedSize = 0.0
    
    # Clean folders
    foreach ($folder in $folders) {
        # Check paused state
        while ([bool]$syncHash["LocalSync"]["Paused"]) {
            Start-Sleep -Milliseconds 100
        }
        
        # Check cancelled state
        if ([bool]$syncHash["LocalSync"]["Cancelled"]) {
            break
        }
        
        $currentIndex++
        $percent = [int](($currentIndex / $totalItems) * 100)
        
        $folderPath = $folder.Path
        $folderName = $folder.FolderName
        $folderSize = $folder.Size
        
        $elapsed = $stopwatch.Elapsed
        $elapsedStr = [string]::Format("{0:00}:{1:00}", $elapsed.Minutes, $elapsed.Seconds)
        
        $remainingStr = "Calculating..."
        if ($currentIndex -gt 3) {
            $avgSecsPerItem = $elapsed.TotalSeconds / $currentIndex
            $remainingSecs = $avgSecsPerItem * ($totalItems - $currentIndex)
            $remMinutes = [int]($remainingSecs / 60)
            $remSeconds = [int]($remainingSecs % 60)
            $remainingStr = [string]::Format("{0:00}:{1:00}", $remMinutes, $remSeconds)
        }
        
        $syncHash["Form"].Invoke($syncHash["DialogUpdate"], $percent, $currentIndex, $totalItems, $elapsedStr, $remainingStr)
        $syncHash["Form"].Invoke($syncHash["DialogLog"], "Cleaning leftover folder: " + $folderPath)
        
        try {
            if (Test-Path $folderPath) {
                # Safe delete or permanent delete based on preferences
                $recycleOption = if ([bool]$syncHash["SendToRecycleBin"]) { 'SendToRecycleBin' } else { 'DeletePermanently' }
                [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($folderPath, 'OnlyErrorDialogs', $recycleOption)
                $successCount++
                $deletedSize += $folderSize
                
                # Remove from ScanResults list
                $match = $null
                foreach ($item in $syncHash["ScanResults"]) {
                    if ($item.Path -eq $folderPath) {
                        $match = $item
                        break
                    }
                }
                if ($match -ne $null) {
                    $syncHash["ScanResults"].Remove($match)
                }
                
                $syncHash["Form"].Invoke($syncHash["DialogLog"], "  [OK] Deleted folder ($recycleOption).")
            } else {
                # Remove from ScanResults list even if already missing from disk
                $match = $null
                foreach ($item in $syncHash["ScanResults"]) {
                    if ($item.Path -eq $folderPath) {
                        $match = $item
                        break
                    }
                }
                if ($match -ne $null) {
                    $syncHash["ScanResults"].Remove($match)
                }
                
                $syncHash["Form"].Invoke($syncHash["DialogLog"], "  [?] Folder already removed.")
            }
        } catch {
            $errMsg = $_.Exception.Message
            $syncHash["Form"].Invoke($syncHash["DialogLog"], "  [X] Failed: $errMsg")
        }
    }
    
    # Store success stats for UI
    $syncHash["CleanResultsCount"] = $successCount
    $syncHash["CleanResultsSize"] = $deletedSize
    
    $syncHash["LocalSync"]["Done"] = $true
    $syncHash["Form"].Invoke($syncHash["DialogClose"])
}


# ----------------- BUTTON AND MENU EVENT HANDLERS -----------------

# Scan Action Trigger
$triggerScan = {
    $scanButton.Enabled = $false
    $scanMenuItem.Enabled = $false
    $cleanButton.Enabled = $false
    $cleanMenuItem.Enabled = $false
    
    $scanButton.Text = "Scanning..."
    $statusLabel.Text = "Scanning items..."
    
    # Scan completion callback (runs on UI thread after dialog closes)
    $onScanComplete = {
        $folderCount = $syncHash["ScanResults"].Count
        
        $totalSize = 0.0
        foreach ($item in $syncHash["ScanResults"]) {
            $totalSize += $item.Size
        }
        
        # Populate Folder Grid view
        $dataGridView.Rows.Clear()
        foreach ($item in $syncHash["ScanResults"]) {
            $rowIndex = $dataGridView.Rows.Add()
            $row = $dataGridView.Rows[$rowIndex]
            $row.Cells["Select"].Value = ($item.Confidence -eq "High (App Uninstalled)")
            $row.Cells["FolderName"].Value = $item.FolderName
            $row.Cells["Path"].Value = $item.Path
            $row.Cells["Size"].Value = $item.Size
            $row.Cells["Confidence"].Value = $item.Confidence
        }
        
        # Determine status string based on cancel flag
        if ([bool]$syncHash["LocalSync"]["Cancelled"]) {
            $statusLabel.Text = "Scan stopped. Found $folderCount leftover folders so far."
        } else {
            $statusLabel.Text = "Scan completed. Found $folderCount leftover folders (" + [Math]::Round($totalSize, 2) + " MB reclaimable)."
        }
        
        # Dynamically set Select All state based on whether all found items are selected
        $allChecked = $true
        foreach ($row in $dataGridView.Rows) {
            if ($row.Cells["Select"].Value -eq $false) { $allChecked = $false; break }
        }
        
        $totalItems = $dataGridView.Rows.Count
        $selectAllCheckbox.Checked = ($totalItems -gt 0 -and $allChecked)
        
        # Reset Buttons
        $scanButton.Text = "Scan"
        $scanButton.Enabled = $true
        $scanMenuItem.Enabled = $true
        $cleanButton.Enabled = ($totalItems -gt 0)
        $cleanMenuItem.Enabled = ($totalItems -gt 0)
    }
    
    Show-ProgressDialog "Scanning Leftovers" "Analyzing" $scanScript $onScanComplete
    
    if ([bool]$syncHash["QuitApp"]) {
        $form.Close()
    }
}

$scanButton.Add_Click($triggerScan)
$scanMenuItem.Add_Click($triggerScan)

# File > Preferences MenuItem Trigger
$prefsMenuItem.Add_Click({
    Show-PreferencesDialog
})

# Select All Checkbox Changed
$selectAllCheckbox.Add_CheckedChanged({
    $isChecked = $selectAllCheckbox.Checked
    foreach ($row in $dataGridView.Rows) {
        $row.Cells["Select"].Value = $isChecked
    }
})

# Clean Action Trigger
$triggerClean = {
    $selectedFolders = [System.Collections.ArrayList]::new()
    foreach ($row in $dataGridView.Rows) {
        if ($row.Cells["Select"].Value -eq $true) {
            $selectedFolders.Add([PSCustomObject]@{
                FolderName = $row.Cells["FolderName"].Value
                Path = $row.Cells["Path"].Value
                Size = $row.Cells["Size"].Value
            }) | Out-Null
        }
    }
    
    $totalSelected = $selectedFolders.Count
    if ($totalSelected -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("Please select at least one item to clean.", "No Items Selected", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
        return
    }
    
    # Prompt for confirmation if enabled in preferences
    if ([bool]$syncHash["PromptBeforeClean"]) {
        $msg = "Are you sure you want to clean $($totalSelected) leftover folders?`n`n- Selected folders will be sent to the Recycle Bin."
        $confirm = [System.Windows.Forms.MessageBox]::Show($msg, "Confirm Cleanup", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
        if ($confirm -eq [System.Windows.Forms.DialogResult]::No) {
            return
        }
    }
    
    $scanButton.Enabled = $false
    $scanMenuItem.Enabled = $false
    $cleanButton.Enabled = $false
    $cleanMenuItem.Enabled = $false
    
    $statusLabel.Text = "Cleaning leftovers..."
    
    # Prep state for background cleaning
    $syncHash["FoldersToClean"].Clear()
    foreach ($item in $selectedFolders) {
        [void]$syncHash["FoldersToClean"].Add($item)
    }
    
    # Cleanup completion callback (runs on UI thread after dialog closes)
    $onCleanComplete = {
        $count = $syncHash["CleanResultsCount"]
        $deletedSize = $syncHash["CleanResultsSize"]
        
        # Clear and reload remaining folders
        $dataGridView.Rows.Clear()
        foreach ($item in $syncHash["ScanResults"]) {
            $rowIndex = $dataGridView.Rows.Add()
            $row = $dataGridView.Rows[$rowIndex]
            $row.Cells["Select"].Value = ($item.Confidence -eq "High (App Uninstalled)")
            $row.Cells["FolderName"].Value = $item.FolderName
            $row.Cells["Path"].Value = $item.Path
            $row.Cells["Size"].Value = $item.Size
            $row.Cells["Confidence"].Value = $item.Confidence
        }
        
        $remainingCount = $syncHash["ScanResults"].Count
        
        # Update selectAllCheckbox status based on remaining items
        $allChecked = $true
        foreach ($row in $dataGridView.Rows) {
            if ($row.Cells["Select"].Value -eq $false) { $allChecked = $false; break }
        }
        $selectAllCheckbox.Checked = ($remainingCount -gt 0 -and $allChecked)
        
        # Reset Buttons
        $scanButton.Text = "Scan"
        $scanButton.Enabled = $true
        $scanMenuItem.Enabled = $true
        
        # Enable Clean button only if we have remaining checked leftovers
        $cleanButton.Enabled = ($remainingCount -gt 0)
        $cleanMenuItem.Enabled = ($remainingCount -gt 0)
        
        if ([bool]$syncHash["LocalSync"]["Cancelled"]) {
            $statusLabel.Text = "Cleanup stopped. Removed $count folders."
            [System.Windows.Forms.MessageBox]::Show("Cleanup stopped.`n`nSuccessfully deleted $count folders.", "Cleanup Stopped", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning)
        } else {
            $statusLabel.Text = "Cleanup complete. Removed $count folders."
            [System.Windows.Forms.MessageBox]::Show("Cleanup complete!`n`nSuccessfully deleted $count folders.", "Cleanup Complete", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
        }
    }
    
    Show-ProgressDialog "Cleaning Leftovers" "Deleting" $cleanScript $onCleanComplete
    
    if ([bool]$syncHash["QuitApp"]) {
        $form.Close()
    }
}

$cleanButton.Add_Click($triggerClean)
$cleanMenuItem.Add_Click($triggerClean)

# About menu item trigger
$aboutMenuItem.Add_Click({
    [System.Windows.Forms.MessageBox]::Show("App Residual Cleaner v1.0`n`nScans Windows AppData directories for leftover folders of uninstalled applications.`n`nBy RiffPointer :D`nStar the GitHub repo if you like this tool!`nhttps://github.com/riffpointer/app-residue-cleaner-powershell", "About App Residual Cleaner", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information)
})

# Exit menu item trigger
$exitMenuItem.Add_Click({
    $form.Close()
})


# ----------------- SHOW APPLICATION & INITIAL LAYOUT SETUP -----------------
# Add controls in the exact reverse Z-order for correct docking priority (last added docks closest to the edge)
$form.Controls.Add($dataGridView) # Docks last (Fill)
$form.Controls.Add($statusStrip)  # Docks Bottom
$form.Controls.Add($controlPanel) # Docks Top (below menu)
$form.Controls.Add($menuStrip)    # Docks Top (absolute top)

# Run Form Dialog loop
[System.Windows.Forms.Application]::Run($form)
