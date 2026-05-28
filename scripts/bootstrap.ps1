param(
    [Parameter(Mandatory = $true)][string]$DomainName,
    [Parameter(Mandatory = $true)][string]$Region,
    [Parameter(Mandatory = $true)][string]$DsrmParameterName,
    [Parameter(Mandatory = $true)][string]$TestUserParameterName
)

$ErrorActionPreference = "Stop"
Start-Transcript -Path "C:\Windows\Temp\bootstrap.log" -Append

try {
    Write-Host "Registering post-promotion scheduled task"
    $ppArgs    = "-NoProfile -ExecutionPolicy Bypass -File C:\Scripts\post-promotion.ps1 -Region `"$Region`" -TestUserParameterName `"$TestUserParameterName`""
    $action    = New-ScheduledTaskAction    -Execute "powershell.exe" -Argument $ppArgs
    $trigger   = New-ScheduledTaskTrigger   -AtStartup
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
    $settings  = New-ScheduledTaskSettingsSet -StartWhenAvailable
    Register-ScheduledTask -TaskName "PostPromotion" -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null

    Write-Host "Fetching DSRM password from SSM ($DsrmParameterName)"
    $dsrmPlain    = (Get-SSMParameter -Name $DsrmParameterName -WithDecryption $true -Region $Region).Value
    $dsrmPassword = ConvertTo-SecureString $dsrmPlain -AsPlainText -Force
    Remove-Variable dsrmPlain

    Write-Host "Installing AD DS role"
    Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools | Out-Null

    $netbios = ($DomainName -split "\.")[0].ToUpper()
    Write-Host "Promoting to forest root ($DomainName, NetBIOS $netbios)"
    Install-ADDSForest `
        -DomainName                   $DomainName `
        -DomainNetbiosName            $netbios `
        -SafeModeAdministratorPassword $dsrmPassword `
        -InstallDns `
        -Force
}
catch {
    Write-Error $_
    throw
}
finally {
    Stop-Transcript
}
