# Install the CLI proxy reconciliation used by the NixOS hosts on native Windows.
#
# The machine keeps its own Codex/OpenCode installations. This script only provides
# the reconciler, a private copy of the proxy key, and a scheduled task that keeps
# native client configuration and model metadata in sync with the endpoint.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File install-windows.ps1
#   $env:CLIPROXY_API_KEY = 'sk-...'; .\install-windows.ps1

[CmdletBinding()]
param(
    [string]$Repo = $(if ($env:AGENT_PROXY_REPO) { $env:AGENT_PROXY_REPO } else { 'https://github.com/LikelyLucid/nixos' }),
    [string]$Checkout = $(if ($env:AGENT_PROXY_CHECKOUT) { $env:AGENT_PROXY_CHECKOUT } else { Join-Path $HOME 'nixos' }),
    [string]$BaseUrl = $(if ($env:CLIPROXY_BASE_URL) { $env:CLIPROXY_BASE_URL } else { 'https://cliproxy.likelylucid.com/v1' }),
    [string]$KeyFile = $(if ($env:CLIPROXY_KEY_FILE) { $env:CLIPROXY_KEY_FILE } else { Join-Path $HOME '.config\cliproxy\client-api-key' }),
    [string]$Clients = $(if ($env:AGENT_PROXY_CLIENTS) { $env:AGENT_PROXY_CLIENTS } else { 'codex,opencode' }),
    [switch]$NoSync
)

$ErrorActionPreference = 'Stop'
$state = Join-Path $HOME '.local\share\agent-proxy'
$venv = Join-Path $state 'venv'
$spec = Join-Path $state 'spec.json'
$run = Join-Path $state 'run.cmd'
$urlFile = Join-Path (Split-Path $KeyFile) 'base-url'
$taskName = 'AgentProxyConfig'

function Say($message) { Write-Host $message }

foreach ($tool in 'git', 'py') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool is required but was not found on PATH" }
}

# 1. Checkout the repository that owns the reconciler and the model mapping.
if (Test-Path (Join-Path $Checkout '.git')) {
    git -C $Checkout fetch --quiet origin main
    git -C $Checkout merge --ff-only --quiet origin/main 2>$null
    if ($LASTEXITCODE -ne 0) { Say "note: $Checkout has local changes; using the checked-out revision" }
} else {
    Say "cloning $Repo into $Checkout"
    git clone --quiet $Repo $Checkout
    if ($LASTEXITCODE -ne 0) { throw "git clone failed" }
}
$script = Join-Path $Checkout 'scripts\agent_proxy_config.py'
if (-not (Test-Path $script)) { throw "reconciler missing at $script" }

# 2. Isolated Python environment: the reconciler needs json5 and tomlkit.
if (-not (Test-Path (Join-Path $venv 'Scripts\python.exe'))) {
    Say "creating $venv"
    py -3 -m venv $venv
    if ($LASTEXITCODE -ne 0) { throw "python venv creation failed" }
}
$python = Join-Path $venv 'Scripts\python.exe'
& $python -m pip install --quiet --upgrade pip
& $python -m pip install --quiet json5 tomlkit
if ($LASTEXITCODE -ne 0) { throw "python package installation failed" }

# 3. Private connection values. The key is supplied once; rotations replace it here.
New-Item -ItemType Directory -Force -Path (Split-Path $KeyFile), $state | Out-Null
if (-not (Test-Path $KeyFile) -or -not (Get-Item $KeyFile).Length) {
    $key = if ($env:CLIPROXY_API_KEY) { $env:CLIPROXY_API_KEY } else {
        (Read-Host -AsSecureString 'CLI proxy API key (sk-...)') | ForEach-Object {
            [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                [Runtime.InteropServices.Marshal]::SecureStringToBSTR($_))
        }
    }
    Set-Content -NoNewline -Encoding ascii -Path $KeyFile -Value ($key.Trim() + "`n")
}
Set-Content -NoNewline -Encoding ascii -Path $urlFile -Value ($BaseUrl.Trim() + "`n")

# Profile directories inherit a user-only ACL; remove inherited access explicitly.
# Full control stays with this user so a rotation can replace the key in place.
foreach ($private in @($KeyFile, $urlFile)) {
    if (Test-Path $private) {
        & icacls.exe $private /inheritance:r /grant:r "$($env:USERNAME):F" | Out-Null
    }
}

# 4. Spec: everything the reconciler may touch, and nothing it may not.
#    "auto" resolves the installed Codex version on every run.
$codex = Get-Command codex -ErrorAction SilentlyContinue
if (-not $codex) { throw "codex was not found on PATH; install it or pass a PATH that contains it" }
$document = [ordered]@{
    home           = $HOME
    key_file       = $KeyFile
    url_file       = $urlFile
    cat_executable = Join-Path $env:SystemRoot 'System32\cmd.exe'
    cat_args       = @('/c', 'type')
    codex_version  = 'auto'
    clients        = @($Clients.Split(',') | Where-Object { $_ })
    restrict_providers = $false
}
$document | ConvertTo-Json -Depth 4 | Set-Content -Encoding ascii -Path $spec

# 5. Scheduled task: run at logon and every 15 minutes afterwards.
#    run.cmd writes its own last-run.log, so the periodic run can stay
#    windowless. Task Scheduler's <Hidden> only hides the task from its own
#    list; a .cmd action still gets a console, which Windows Terminal shows as a
#    window. run-hidden.vbs is started by wscript.exe and launches run.cmd with
#    a hidden window, so nothing flashes on screen every 15 minutes.
$pull = if ($NoSync) { 'rem sync disabled' } else { "git -C `"$Checkout`" pull --ff-only --quiet" }
@(
    '@echo off'
    'rem Reconcile native agent configuration. Output goes to last-run.log so the'
    'rem periodic run can stay windowless (see run-hidden.vbs).'
    'setlocal enabledelayedexpansion'
    'set "log=%~dp0last-run.log"'
    '('
    '  echo [%DATE% %TIME%] agent proxy reconciler'
    "  $pull"
    "  `"$python`" `"$script`" --spec `"$spec`""
    '  echo exit=!ERRORLEVEL!'
    ') > "%log%" 2>&1'
    'endlocal'
) | Set-Content -Encoding ascii -Path $run

$hidden = Join-Path $state 'run-hidden.vbs'
@(
    "' Run the agent proxy reconciler without a console window."
    "'"
    "' run-hidden.vbs is started by wscript.exe, a GUI-subsystem host, and runs"
    "' run.cmd with a hidden window. Task Scheduler's <Hidden> alone would still"
    "' show the console (as a Windows Terminal window on current Windows)."
    'Option Explicit'
    ''
    'Dim sh, q, run'
    'Set sh = CreateObject("WScript.Shell")'
    'q = Chr(34)'
    "run = `"$run`""
    ''
    "sh.CurrentDirectory = `"$HOME`""
    'sh.Run q & run & q, 0, False'
) | Set-Content -Encoding ascii -Path $hidden

$wscript = Join-Path $env:SystemRoot 'System32\wscript.exe'
$userId = "$env:USERDOMAIN\$env:USERNAME"
$startBoundary = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss")
# A repetition needs a StartBoundary, which the PowerShell cmdlets omit on a
# logon trigger, so the task is registered from XML. The time trigger anchors
# the 15-minute cadence; the logon trigger catches a machine that was off.
$xml = @"
<?xml version="1.0" encoding="UTF-16"?>
<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">
  <RegistrationInfo>
    <Description>Reconcile native AI agent configuration from the CLI proxy endpoint</Description>
  </RegistrationInfo>
  <Triggers>
    <TimeTrigger>
      <StartBoundary>$startBoundary</StartBoundary>
      <Enabled>true</Enabled>
      <Repetition>
        <Interval>PT15M</Interval>
        <StopAtDurationEnd>false</StopAtDurationEnd>
      </Repetition>
    </TimeTrigger>
    <LogonTrigger>
      <Enabled>true</Enabled>
      <UserId>$userId</UserId>
      <Repetition>
        <Interval>PT15M</Interval>
        <StopAtDurationEnd>false</StopAtDurationEnd>
      </Repetition>
    </LogonTrigger>
  </Triggers>
  <Principals>
    <Principal id="Author">
      <UserId>$userId</UserId>
      <LogonType>InteractiveToken</LogonType>
      <RunLevel>LeastPrivilege</RunLevel>
    </Principal>
  </Principals>
  <Settings>
    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>
    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>
    <AllowHardTerminate>true</AllowHardTerminate>
    <StartWhenAvailable>true</StartWhenAvailable>
    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>
    <IdleSettings>
      <StopOnIdleEnd>false</StopOnIdleEnd>
      <RestartOnIdle>false</RestartOnIdle>
    </IdleSettings>
    <AllowStartOnDemand>true</AllowStartOnDemand>
    <Enabled>true</Enabled>
    <Hidden>true</Hidden>
    <RunOnlyIfIdle>false</RunOnlyIfIdle>
    <WakeToRun>false</WakeToRun>
    <ExecutionTimeLimit>PT10M</ExecutionTimeLimit>
    <Priority>7</Priority>
  </Settings>
  <Actions Context="Author">
    <Exec>
      <Command>$wscript</Command>
      <Arguments>//B //Nologo "$hidden"</Arguments>
      <WorkingDirectory>$HOME</WorkingDirectory>
    </Exec>
  </Actions>
</Task>
"@
try {
    Register-ScheduledTask -TaskName $taskName -Xml $xml -Force | Out-Null
} catch {
    # Registering without elevation is not always allowed; schtasks creates a user task.
    Say "falling back to schtasks: $($_.Exception.Message)"
    & schtasks.exe /Create /TN $taskName /SC MINUTE /MO 15 /TR "`"$wscript`" //B //Nologo `"$hidden`"" /F | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "scheduled task registration failed" }
}

Say "running the reconciler once (output in $state\last-run.log)"
& $run
if ($LASTEXITCODE -ne 0) { throw "reconciler failed; nothing was replaced" }

Say "installed scheduled task $taskName (every 15 minutes, at logon)"
Say "verify: codex --version ; opencode models"
if ($NoSync) { Say "repository sync is disabled (-NoSync)" }
