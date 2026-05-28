param(
    [Parameter(Mandatory = $true)][string]$Region,
    [Parameter(Mandatory = $true)][string]$TestUserParameterName
)

$ErrorActionPreference = "Stop"
Start-Transcript -Path "C:\Windows\Temp\post-promotion.log" -Append

try {
    Write-Host "Waiting for AD Web Services to come online"
    $deadline = (Get-Date).AddMinutes(15)
    do {
        Start-Sleep -Seconds 10
        $ready = $false
        try {
            if ((Get-Service -Name ADWS -ErrorAction Stop).Status -eq "Running") {
                Get-ADDomain -ErrorAction Stop | Out-Null
                $ready = $true
            }
        } catch { $ready = $false }
        if ((Get-Date) -gt $deadline) { throw "Timed out waiting for AD to come online" }
    } until ($ready)

    $domainDN = (Get-ADDomain).DistinguishedName

    $ouName = "TestOU"
    $ouDN   = "OU=$ouName,$domainDN"
    Write-Host "Ensuring OU: $ouDN"
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$ouName'" -SearchBase $domainDN -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $ouName -Path $domainDN -ProtectedFromAccidentalDeletion $false | Out-Null
    }

    Write-Host "Fetching test user password from SSM ($TestUserParameterName)"
    $testPlain    = (Get-SSMParameter -Name $TestUserParameterName -WithDecryption $true -Region $Region).Value
    $testPassword = ConvertTo-SecureString $testPlain -AsPlainText -Force
    Remove-Variable testPlain

    $userName = "testuser"
    Write-Host "Ensuring user: $userName in $ouDN"
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$userName'" -ErrorAction SilentlyContinue)) {
        New-ADUser `
            -Name                 $userName `
            -SamAccountName       $userName `
            -UserPrincipalName    "$userName@$((Get-ADDomain).DNSRoot)" `
            -Path                 $ouDN `
            -AccountPassword      $testPassword `
            -Enabled              $true `
            -PasswordNeverExpires $true `
            -ChangePasswordAtLogon $false | Out-Null
    }

    $gpoNotepad = "Auto-Launch Notepad"
    Write-Host "Ensuring GPO: $gpoNotepad (linked to domain root)"
    if (-not (Get-GPO -Name $gpoNotepad -ErrorAction SilentlyContinue)) {
        New-GPO -Name $gpoNotepad | Out-Null
    }
    Set-GPRegistryValue -Name $gpoNotepad `
        -Key       "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" `
        -ValueName "AutoNotepad" `
        -Type      String `
        -Value     "notepad.exe" | Out-Null
    if (-not ((Get-GPInheritance -Target $domainDN).GpoLinks | Where-Object { $_.DisplayName -eq $gpoNotepad })) {
        New-GPLink -Name $gpoNotepad -Target $domainDN -LinkEnabled Yes | Out-Null
    }

    $gpoRestrictC = "Restrict C Drive"
    Write-Host "Ensuring GPO: $gpoRestrictC (linked to $ouDN only)"
    if (-not (Get-GPO -Name $gpoRestrictC -ErrorAction SilentlyContinue)) {
        New-GPO -Name $gpoRestrictC | Out-Null
    }
    $explorerKey = "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer"
    Set-GPRegistryValue -Name $gpoRestrictC -Key $explorerKey -ValueName "NoDrives"      -Type DWord -Value 4 | Out-Null
    Set-GPRegistryValue -Name $gpoRestrictC -Key $explorerKey -ValueName "NoViewOnDrive" -Type DWord -Value 4 | Out-Null
    if (-not ((Get-GPInheritance -Target $ouDN).GpoLinks | Where-Object { $_.DisplayName -eq $gpoRestrictC })) {
        New-GPLink -Name $gpoRestrictC -Target $ouDN -LinkEnabled Yes | Out-Null
    }

    Write-Host "Registering DailyReboot scheduled task"
    $action    = New-ScheduledTaskAction    -Execute "shutdown.exe" -Argument "/r /t 60 /f"
    $trigger   = New-ScheduledTaskTrigger   -Daily -At 3am
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
    Register-ScheduledTask -TaskName "DailyReboot" -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null

    Write-Host "Removing one-shot PostPromotion task"
    Unregister-ScheduledTask -TaskName "PostPromotion" -Confirm:$false
}
catch {
    Write-Error $_
    throw
}
finally {
    Stop-Transcript
}
