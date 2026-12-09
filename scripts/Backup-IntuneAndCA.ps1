<#
.SYNOPSIS
    Exporta politicas do Conditional Access e Microsoft Intune em JSON para versionamento e rollback.

.DESCRIPTION
    Conecta-se ao Microsoft Graph em modo somente leitura e salva snapshots das politicas
    de Acesso Condicional, Conformidade, Restricoes de Enrollment e App Protection (iOS/Android)
    dentro da pasta backups/<timestamp>-<Label>/.

.PARAMETER Label
    Identificador curto do momento do backup (ex.: pre-piloto, piloto-reportonly, producao-on).

.EXAMPLE
    .\scripts\Backup-IntuneAndCA.ps1 -Label "pre-piloto"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidatePattern('^[a-zA-Z0-9_-]+$')]
    [string]$Label = "snapshot"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Export-GraphCollection {
    <#
    .SYNOPSIS
        Consulta um endpoint paginado do Microsoft Graph e salva o resultado em JSON.
    #>
    param(
        [Parameter(Mandatory = $true)]
        [string]$Uri,

        [Parameter(Mandatory = $true)]
        [string]$OutputPath
    )

    $items = [System.Collections.Generic.List[object]]::new()
    $nextUri = $Uri

    while (-not [string]::IsNullOrWhiteSpace($nextUri)) {
        $response = Invoke-MgGraphRequest -Method GET -Uri $nextUri -OutputType PSObject
        if ($null -ne $response.value) {
            foreach ($item in $response.value) {
                $items.Add($item)
            }
        }
        $nextUri = $response.'@odata.nextLink'
    }

    $items | ConvertTo-Json -Depth 12 | Set-Content -Path $OutputPath -Encoding UTF8
    Write-Host "[OK] Exportados $($items.Count) item(ns) -> $OutputPath" -ForegroundColor Green
}

if (-not (Get-Module -ListAvailable -Name "Microsoft.Graph.Authentication")) {
    throw "Modulo 'Microsoft.Graph.Authentication' nao encontrado. Instale com: Install-Module Microsoft.Graph.Authentication -Scope CurrentUser"
}

Import-Module Microsoft.Graph.Authentication -ErrorAction Stop

$scopes = @(
    "Policy.Read.All",
    "DeviceManagementConfiguration.Read.All",
    "DeviceManagementApps.Read.All"
)

Write-Host "Conectando ao Microsoft Graph (somente leitura)..." -ForegroundColor Cyan
Connect-MgGraph -Scopes $scopes -NoWelcome

$repoRoot = Split-Path -Path $PSScriptRoot -Parent
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$targetDir = Join-Path -Path $repoRoot -ChildPath "backups\$timestamp-$Label"
New-Item -ItemType Directory -Path $targetDir -Force | Out-Null

$exports = @(
    @{
        Name = "conditional-access-policies.json"
        Uri  = "https://graph.microsoft.com/v1.0/identity/conditionalAccess/policies"
    },
    @{
        Name = "intune-compliance-policies.json"
        Uri  = "https://graph.microsoft.com/v1.0/deviceManagement/deviceCompliancePolicies?`$expand=assignments"
    },
    @{
        Name = "intune-enrollment-configurations.json"
        Uri  = "https://graph.microsoft.com/v1.0/deviceManagement/deviceEnrollmentConfigurations"
    },
    @{
        Name = "intune-mam-ios-policies.json"
        Uri  = "https://graph.microsoft.com/v1.0/deviceAppManagement/iosManagedAppProtections?`$expand=assignments"
    },
    @{
        Name = "intune-mam-android-policies.json"
        Uri  = "https://graph.microsoft.com/v1.0/deviceAppManagement/androidManagedAppProtections?`$expand=assignments"
    }
)

try {
    foreach ($export in $exports) {
        $outFile = Join-Path -Path $targetDir -ChildPath $export.Name
        try {
            Export-GraphCollection -Uri $export.Uri -OutputPath $outFile
        }
        catch {
            Write-Warning "Falha ao exportar $($export.Name): $($_.Exception.Message)"
        }
    }
}
finally {
    Disconnect-MgGraph | Out-Null
}

Write-Host "`nBackup concluido em: $targetDir" -ForegroundColor Cyan
Write-Host "Revise os arquivos antes de executar 'git add' e 'git commit'." -ForegroundColor Yellow
