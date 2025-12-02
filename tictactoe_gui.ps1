# Tic-Tac-Toe GUI Game - Stabile Version (ohne Drawing2D)
# Verzeichnis: C:\users\raonar.haxhiu\documents\lehre\tbz\m122\tic-tac-toe

# Erforderliche Assemblys laden
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# --- Globale Konfiguration ---
$script:BaseDir = "C:\users\raonar.haxhiu\documents\lehre\tbz\m122\tic-tac-toe"
$script:gameHistoryFile = Join-Path $script:BaseDir "game_history.csv"
$script:rulesFile = Join-Path $script:BaseDir "rules.txt"

# Spielzustand
$script:gameBoard = @("", "", "", "", "", "", "", "", "")
$script:currentPlayer = "X"
$script:gameActive = $true
$script:player1Name = ""
$script:player2Name = ""
$script:gameMode = ""
$script:difficulty = ""
$script:boardCells = @()

# --- Modernes Design-Theme ---
$script:Theme = @{
    BackColor       = [System.Drawing.Color]::FromArgb(30, 30, 30)
    ForeColor       = [System.Drawing.Color]::White
    PanelColor      = [System.Drawing.Color]::FromArgb(45, 45, 48)
    AccentColor     = [System.Drawing.Color]::FromArgb(0, 122, 204)
    PlayerXColor    = [System.Drawing.Color]::FromArgb(0, 255, 255)
    PlayerOColor    = [System.Drawing.Color]::FromArgb(255, 255, 0)
    Font            = "Segoe UI"
    FontSizeNormal  = 12
    FontSizeLarge   = 16
    FontSizeTitle   = 24
    FontSizeBoard   = 48
}

# --- Initialisierung der Dateien ---
if (-not (Test-Path $script:gameHistoryFile)) {
    "Datum;Spieler 1;Spieler 2;Gewinner" | Out-File -FilePath $script:gameHistoryFile -Encoding utf8
}
if (-not (Test-Path $script:rulesFile)) {
    @"
Tic-Tac-Toe Regeln:

1. Das Spiel wird auf einem 3x3 Gitter gespielt.
2. Zwei Spieler nehmen abwechselnd Plaetze ein, einer mit 'X' und der andere mit 'O'.
3. Der erste Spieler, der 3 seiner Markierungen in einer horizontalen, vertikalen oder diagonalen Reihe platziert, gewinnt.
4. Wenn alle 9 Felder gefuellt sind und kein Spieler gewonnen hat, endet das Spiel unentschieden.
"@ | Out-File -FilePath $script:rulesFile -Encoding utf8
}

# --- Hilfsfunktionen ---

function Get-RandomUsername {
    # Freie API: randomuser.me — gibt JSON mit Feld results[0].name.first/last
    $resp = Invoke-RestMethod -Uri "https://randomuser.me/api/" -ErrorAction Stop
    $first = $resp.results[0].name.first
    $last  = $resp.results[0].name.last
    return "$first $last"
}

function Get-LoserJoke {
    $resp = Invoke-RestMethod -Uri "https://official-joke-api.appspot.com/random_joke" -ErrorAction Stop
    return $resp.punchline
}


function Check-GameResult {
    $winningCombinations = @(@(0,1,2),@(3,4,5),@(6,7,8),@(0,3,6),@(1,4,7),@(2,5,8),@(0,4,8),@(2,4,6))
    foreach ($combo in $winningCombinations) {
        if ($script:gameBoard[$combo[0]] -ne "" -and $script:gameBoard[$combo[0]] -eq $script:gameBoard[$combo[1]] -and $script:gameBoard[$combo[0]] -eq $script:gameBoard[$combo[2]]) {
            $winnerSymbol = $script:gameBoard[$combo[0]]
            $winnerName = if ($winnerSymbol -eq "X") { $script:player1Name } else { $script:player2Name }
            $loserName = if ($winnerSymbol -eq "X") { $script:player2Name } else { $script:player1Name }
            $script:gameActive = $false
            Show-EndGameSequence -Winner $winnerName -Loser $loserName -IsDraw $false
            Save-GameHistory -Winner $winnerName
            return $true
        }
    }
    if (-not ($script:gameBoard -contains "")) {
        $script:gameActive = $false
        Show-EndGameSequence -Winner "Niemand" -Loser "Niemand" -IsDraw $true
        Save-GameHistory -Winner "Unentschieden"
        return $true
    }
    return $false
}

function Show-EndGameSequence($Winner, $Loser, $IsDraw) {
    if (-not $IsDraw) { [System.Windows.Forms.MessageBox]::Show("Hey $Loser, `n`n$(Get-LoserJoke)","Fuer den Verlierer","OK","Exclamation") }
    $message = if ($IsDraw) { "Unentschieden!" } else { "$Winner gewinnt!" }
    $resultDialog = New-Object System.Windows.Forms.Form
    $resultDialog.Text = "Spielende"
    $resultDialog.Size = New-Object System.Drawing.Size(400, 200)
    $resultDialog.StartPosition = "CenterScreen"
    $resultDialog.FormBorderStyle = "FixedDialog"
    $resultDialog.MaximizeBox = $false
    $resultDialog.BackColor = $script:Theme.BackColor
    $resultDialog.TopMost = $true
    $resultLabel = New-Object System.Windows.Forms.Label
    $resultLabel.Text = $message
    $resultLabel.Font = New-Object System.Drawing.Font($script:Theme.Font, $script:Theme.FontSizeTitle, [System.Drawing.FontStyle]::Bold)
    $resultLabel.ForeColor = $script:Theme.AccentColor
    $resultLabel.TextAlign = "MiddleCenter"
    $resultLabel.Dock = "Top"
    $resultLabel.Height = 60
    $resultDialog.Controls.Add($resultLabel)
    $buttonPanel = New-Object System.Windows.Forms.FlowLayoutPanel
    $buttonPanel.Dock = "Fill"
    $buttonPanel.FlowDirection = "TopDown"
    $playAgainButton = New-ModernButton -Text "Erneut spielen" -Width 350 -OnClick { Reset-CurrentGame; $resultDialog.Close() }
    $menuButton = New-ModernButton -Text "Zurueck zum Menue" -Width 350 -OnClick { $resultDialog.Close(); if ($script:gameForm -and -not $script:gameForm.IsDisposed) { $script:gameForm.Dispose() }; Show-MainMenu }
    $buttonPanel.Controls.Add($playAgainButton)
    $buttonPanel.Controls.Add($menuButton)
    $resultDialog.Controls.Add($buttonPanel)
    $resultDialog.ShowDialog()
}

function Reset-CurrentGame {
    $script:gameBoard = @("", "", "", "", "", "", "", "", "")
    $script:currentPlayer = "X"
    $script:gameActive = $true
    foreach ($cell in $script:boardCells) {
        $cell.Text = ""
        $cell.Enabled = $true
        $cell.BackColor = $script:Theme.BackColor
    }
    $script:statusLabel.Text = "$($script:player1Name) ist am Zug"
}

function Save-GameHistory($Winner) {
    $date = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$date;$script:player1Name;$script:player2Name;$Winner" | Out-File -FilePath $script:gameHistoryFile -Append -Encoding utf8
}

# --- KI-Logik ---
function Get-ComputerMove-Easy { $availableMoves = 0..8 | Where-Object { $script:gameBoard[$_] -eq "" }; return Get-Random -InputObject $availableMoves }
function Get-ComputerMove-Normal { if ((Get-Random -Maximum 100) -lt 50) { return Get-ComputerMove-Hard } else { return Get-ComputerMove-Easy } }
function Get-ComputerMove-Hard { $bestScore = -999; $bestMove = -1; for ($i = 0; $i -lt 9; $i++) { if ($script:gameBoard[$i] -eq "") { $script:gameBoard[$i] = "O"; $score = Minimax -Board $script:gameBoard -Depth 0 -IsMaximizing $false; $script:gameBoard[$i] = ""; if ($score -gt $bestScore) { $bestScore = $score; $bestMove = $i } } } return $bestMove }
function Minimax($Board, $Depth, $IsMaximizing) {
    $result = CheckWinnerForBoard -Board $Board
    if ($result -ne "null") {
        switch ($result) {
            "O" { return 10 - $Depth }
            "X" { return $Depth - 10 }
            "draw" { return 0 }
        }
    }
    if ($IsMaximizing) {
        $bestScore = -999
        for ($i = 0; $i -lt 9; $i++) {
            if ($Board[$i] -eq "") {
                $Board[$i] = "O"
                $score = Minimax -Board $Board -Depth ($Depth + 1) -IsMaximizing $false
                $Board[$i] = ""
                $bestScore = [Math]::Max($score, $bestScore)
            }
        }
        return $bestScore
    } else {
        $bestScore = 999
        for ($i = 0; $i -lt 9; $i++) {
            if ($Board[$i] -eq "") {
                $Board[$i] = "X"
                $score = Minimax -Board $Board -Depth ($Depth + 1) -IsMaximizing $true
                $Board[$i] = ""
                $bestScore = [Math]::Min($score, $bestScore)
            }
        }
        return $bestScore
    }
}
function CheckWinnerForBoard($Board) {
    $winningCombinations = @(@(0,1,2),@(3,4,5),@(6,7,8),@(0,3,6),@(1,4,7),@(2,5,8),@(0,4,8),@(2,4,6))
    foreach ($combo in $winningCombinations) {
        if ($Board[$combo[0]] -ne "" -and $Board[$combo[0]] -eq $Board[$combo[1]] -and $Board[$combo[0]] -eq $Board[$combo[2]]) { return $Board[$combo[0]] }
    }
    if (-not ($Board -contains "")) { return "draw" }
    return "null"
}

# --- GUI-Erstellung ---
function New-ModernButton {
    param ([string]$Text, [scriptblock]$OnClick, [int]$Width=300, [int]$Height=50)
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $Text
    $btn.Size = New-Object System.Drawing.Size($Width,$Height)
    $btn.Font = New-Object System.Drawing.Font($script:Theme.Font, $script:Theme.FontSizeNormal)
    $btn.ForeColor = $script:Theme.ForeColor
    $btn.BackColor = $script:Theme.PanelColor
    $btn.FlatStyle = "Flat"
    $btn.FlatAppearance.BorderSize = 0
    $btn.Cursor = "Hand"
    $btn.Add_MouseEnter({ $this.BackColor = $script:Theme.AccentColor })
    $btn.Add_MouseLeave({ $this.BackColor = $script:Theme.PanelColor })
    if ($OnClick) { $btn.Add_Click($OnClick) }
    return $btn
}

# --- Hauptmenue ---
function Show-MainMenu {
    $mainForm = New-Object System.Windows.Forms.Form
    $mainForm.Text = "Tic-Tac-Toe"
    $mainForm.Size = New-Object System.Drawing.Size(420,600)
    $mainForm.StartPosition = "CenterScreen"
    $mainForm.FormBorderStyle = "FixedDialog"
    $mainForm.MaximizeBox = $false
    $mainForm.BackColor = $script:Theme.BackColor

    $titleLabel = New-Object System.Windows.Forms.Label
    $titleLabel.Text = "Tic-Tac-Toe"
    $titleLabel.Location = New-Object System.Drawing.Point(50,40)
    $titleLabel.Size = New-Object System.Drawing.Size(320,50)
    $titleLabel.Font = New-Object System.Drawing.Font($script:Theme.Font,$script:Theme.FontSizeTitle,[System.Drawing.FontStyle]::Bold)
    $titleLabel.ForeColor = $script:Theme.AccentColor
    $titleLabel.TextAlign = "MiddleCenter"
    $mainForm.Controls.Add($titleLabel)

    $clockLabel = New-Object System.Windows.Forms.Label
    $clockLabel.Location = New-Object System.Drawing.Point(310,15)
    $clockLabel.Size = New-Object System.Drawing.Size(100,30)
    $clockLabel.Font = New-Object System.Drawing.Font("Consolas",14)
    $clockLabel.ForeColor = [System.Drawing.Color]::LightGray
    $clockLabel.TextAlign = "MiddleCenter"
    $mainForm.Controls.Add($clockLabel)

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 1000
    $timer.Add_Tick({ $clockLabel.Text = (Get-Date -Format "HH:mm:ss") })
    $timer.Start()
    $mainForm.Add_FormClosing({ $timer.Stop() })

    $buttonPanel = New-Object System.Windows.Forms.FlowLayoutPanel
    $buttonPanel.Location = New-Object System.Drawing.Point(60,120)
    $buttonPanel.Size = New-Object System.Drawing.Size(300,400)
    $buttonPanel.FlowDirection = "TopDown"
    $buttonPanel.BackColor = $script:Theme.BackColor
    
    $buttonPanel.Controls.Add((New-ModernButton -Text "Gegen einen Menschen spielen" -OnClick { $script:gameMode="Mensch"; $mainForm.Close(); Show-GameForm }))
    $buttonPanel.Controls.Add((New-ModernButton -Text "Gegen den Computer spielen" -OnClick { $script:gameMode="Computer"; $mainForm.Close(); Show-DifficultySelection }))
    $buttonPanel.Controls.Add((New-ModernButton -Text "Spielregeln anzeigen" -OnClick { Show-Rules }))
    $buttonPanel.Controls.Add((New-ModernButton -Text "Beenden" -OnClick { $mainForm.Close() }))
    $mainForm.Controls.Add($buttonPanel)
    $mainForm.ShowDialog()
}

# --- Difficulty Selection ---
function Show-DifficultySelection {
    $diffForm = New-Object System.Windows.Forms.Form
    $diffForm.Text = "Schwierigkeitsgrad"
    $diffForm.Size = New-Object System.Drawing.Size(420,400)
    $diffForm.StartPosition = "CenterScreen"
    $diffForm.FormBorderStyle = "FixedDialog"
    $diffForm.MaximizeBox = $false
    $diffForm.BackColor = $script:Theme.BackColor
    $titleLabel = New-Object System.Windows.Forms.Label
    $titleLabel.Text = "Schwierigkeitsgrad waehlen"
    $titleLabel.Location = New-Object System.Drawing.Point(50,40)
    $titleLabel.Size = New-Object System.Drawing.Size(320,50)
    $titleLabel.Font = New-Object System.Drawing.Font($script:Theme.Font,$script:Theme.FontSizeLarge,[System.Drawing.FontStyle]::Bold)
    $titleLabel.ForeColor = $script:Theme.AccentColor
    $titleLabel.TextAlign = "MiddleCenter"
    $diffForm.Controls.Add($titleLabel)
    $buttonPanel = New-Object System.Windows.Forms.FlowLayoutPanel
    $buttonPanel.Location = New-Object System.Drawing.Point(60,120)
    $buttonPanel.Size = New-Object System.Drawing.Size(300,200)
    $buttonPanel.FlowDirection = "TopDown"
    $difficulties = @("Leicht","Normal","Schwer")
    foreach ($diff in $difficulties) {
        $buttonPanel.Controls.Add((New-ModernButton -Text $diff -OnClick { $script:difficulty=$this.Text; $diffForm.Close(); Show-GameForm }))
    }
    $diffForm.Controls.Add($buttonPanel)
    $diffForm.ShowDialog()
}

# --- Show Game Form ---
function Show-GameForm {
    $script:gameBoard = @("", "", "", "", "", "", "", "", "")
    $script:currentPlayer = "X"
    $script:gameActive = $true
    $script:player1Name = Get-RandomUsername
    $script:player2Name = if ($script:gameMode -eq "Computer") { "Computer" } else { Get-RandomUsername }

    $script:boardCells = @()
    $script:gameForm = New-Object System.Windows.Forms.Form
    $script:gameForm.Text = "Tic-Tac-Toe"
    $script:gameForm.Size = New-Object System.Drawing.Size(420,600)
    $script:gameForm.StartPosition = "CenterScreen"
    $script:gameForm.FormBorderStyle = "FixedDialog"
    $script:gameForm.MaximizeBox = $false
    $script:gameForm.BackColor = $script:Theme.BackColor

    # --- Spieler-Anzeige über dem Brett ---
    $playerPanel = New-Object System.Windows.Forms.Panel
    $playerPanel.Location = New-Object System.Drawing.Point(20, 20)
    $playerPanel.Size = New-Object System.Drawing.Size(360,50)
    $playerPanel.BackColor = $script:Theme.BackColor

    $player1Label = New-Object System.Windows.Forms.Label
    $player1Label.Text = $script:player1Name
    $player1Label.Font = New-Object System.Drawing.Font($script:Theme.Font, $script:Theme.FontSizeNormal, [System.Drawing.FontStyle]::Bold)
    $player1Label.ForeColor = $script:Theme.PlayerXColor
    $player1Label.TextAlign = "MiddleLeft"
    $player1Label.Size = New-Object System.Drawing.Size(170,50)
    $player1Label.Location = New-Object System.Drawing.Point(0,0)
    $playerPanel.Controls.Add($player1Label)

    $player2Label = New-Object System.Windows.Forms.Label
    $player2Label.Text = $script:player2Name
    $player2Label.Font = New-Object System.Drawing.Font($script:Theme.Font, $script:Theme.FontSizeNormal, [System.Drawing.FontStyle]::Bold)
    $player2Label.ForeColor = $script:Theme.PlayerOColor
    $player2Label.TextAlign = "MiddleRight"
    $player2Label.Size = New-Object System.Drawing.Size(170,50)
    $player2Label.Location = New-Object System.Drawing.Point(190,0)
    $playerPanel.Controls.Add($player2Label)

    $script:gameForm.Controls.Add($playerPanel)

    # --- Statuslabel ---
    $script:statusLabel = New-Object System.Windows.Forms.Label
    $script:statusLabel.Text = "$($script:player1Name) ist am Zug"
    $script:statusLabel.Font = New-Object System.Drawing.Font($script:Theme.Font, $script:Theme.FontSizeNormal, [System.Drawing.FontStyle]::Bold)
    $script:statusLabel.ForeColor = $script:Theme.ForeColor
    $script:statusLabel.Size = New-Object System.Drawing.Size(360,30)
    $script:statusLabel.Location = New-Object System.Drawing.Point(20,80)
    $script:gameForm.Controls.Add($script:statusLabel)

    # --- Brett ---
    $boardPanel = New-Object System.Windows.Forms.TableLayoutPanel
    $boardPanel.Location = New-Object System.Drawing.Point(20,120)
    $boardPanel.Size = New-Object System.Drawing.Size(360,360)
    $boardPanel.ColumnCount = 3
    $boardPanel.RowCount = 3
    $boardPanel.BackColor = $script:Theme.BackColor
    $boardPanel.CellBorderStyle = "Single"
    for ($i = 0; $i -lt 3; $i++) {
        $boardPanel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent,33.33)))
        $boardPanel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent,33.33)))
    }

for ($i=0;$i -lt 9;$i++) {
    $cell = New-Object System.Windows.Forms.Button
    $cell.Dock = "Fill"
    $cell.Font = New-Object System.Drawing.Font($script:Theme.Font, $script:Theme.FontSizeBoard, [System.Drawing.FontStyle]::Bold)
    $cell.BackColor = $script:Theme.BackColor
    $cell.FlatStyle = "Flat"
    $cell.UseVisualStyleBackColor = $false   # <<< WICHTIG damit ForeColor funktioniert
    $cell.Tag = $i
    $boardPanel.Controls.Add($cell)
    $script:boardCells += $cell

    $cell.Add_Click({
        if (-not $script:gameActive -or $script:gameBoard[$this.Tag] -ne "" -or ($script:gameMode -eq "Computer" -and $script:currentPlayer -eq "O")) { return }

        # Spielzug auf dem Board speichern
        $script:gameBoard[$this.Tag] = $script:currentPlayer

        # Text und Farbe korrekt setzen
        $this.Text = $script:currentPlayer
        if ($script:currentPlayer -eq "X") {
            $this.ForeColor = [System.Drawing.Color]::FromArgb(0, 255, 255)   # <<< X-Farbe
        } else {
            $this.ForeColor = [System.Drawing.Color]::FromArgb(255, 255, 0)
        }

        $this.Enabled = $false
        $this.BackColor = $script:Theme.PanelColor

        if (Check-GameResult) { return }

        # Spieler wechseln
        $script:currentPlayer = if ($script:currentPlayer -eq "X") { "O" } else { "X" }
        $currentPlayerName = if ($script:currentPlayer -eq "X") { $script:player1Name } else { $script:player2Name }
        $script:statusLabel.Text = "$currentPlayerName ist am Zug"

        # Computerzug, falls aktiviert
        if ($script:gameMode -eq "Computer" -and $script:currentPlayer -eq "O" -and $script:gameActive) {
            $script:statusLabel.Text = "Computer denkt nach..."
            $script:gameForm.Refresh()
            Start-Sleep -Milliseconds 600

            $move = -1
            switch ($script:difficulty) {
                "Leicht"  { $move = Get-ComputerMove-Easy }
                "Normal"  { $move = Get-ComputerMove-Normal }
                "Schwer"  { $move = Get-ComputerMove-Hard }
            }

            $script:gameBoard[$move] = "O"
            $cellButton = $script:boardCells[$move]
            $cellButton.Text = "O"
            $cellButton.ForeColor = [System.Drawing.Color]::FromArgb(255, 255, 0)   # <<< O-Farbe
            $cellButton.Enabled = $false
            $cellButton.BackColor = $script:Theme.PanelColor

            if (Check-GameResult) { return }
            $script:currentPlayer = "X"
            $script:statusLabel.Text = "$($script:player1Name) ist am Zug"
        }
    })
}

    $script:gameForm.Controls.Add($boardPanel)
    $script:gameForm.ShowDialog()
}

# --- Regeln anzeigen ---
function Show-Rules {
    $rulesText = Get-Content -Path $script:rulesFile -Raw
    [System.Windows.Forms.MessageBox]::Show($rulesText,"Spielregeln","OK","Information")
}

# --- Spiel starten ---
Show-MainMenu
