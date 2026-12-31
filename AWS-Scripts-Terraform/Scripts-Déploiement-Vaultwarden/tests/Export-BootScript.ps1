<#
.SYNOPSIS
    Writes the user_data script and the Caddyfile of main.tf to two files, so that
    bash, ShellCheck and Caddy can check them. Terraform only sees them as text.

.DESCRIPTION
    Reads main.tf only: no Terraform, no AWS account. The ${var...} values are
    replaced by example values. The script stops with an error if a block or a
    value is not recognized, so a change in main.tf cannot be skipped silently.

.EXAMPLE
    ./Export-BootScript.ps1 -OutputPath ./out
#>
[CmdletBinding()]
param(
    [string] $MainTf = (Join-Path (Split-Path -Parent $PSScriptRoot) 'main.tf'),
    [Parameter(Mandatory = $true)] [string] $OutputPath
)

$ErrorActionPreference = 'Stop'

$values = @{
    'domain_name'       = 'vault.example.com'
    'vaultwarden_image' = 'vaultwarden/server:1.0.0'
    'signups_allowed'   = 'true'
}

$text = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $MainTf).ProviderPath).Replace("`r`n", "`n")

$block = [regex]::Match($text, '(?s)base64encode\(<<-EOF\n(.*?)\n[ ]*EOF\n')
if (-not $block.Success) { throw "No user_data block found in $MainTf" }

# Like <<- in Terraform: remove the smallest indentation from every line
$lines = $block.Groups[1].Value -split "`n"
$indent = ($lines | Where-Object { $_.Trim() } | ForEach-Object { $_.Length - $_.TrimStart(' ').Length } | Measure-Object -Minimum).Minimum
$script = ($lines | ForEach-Object { if ($_.Length -ge $indent) { $_.Substring($indent) } else { '' } }) -join "`n"

foreach ($name in $values.Keys) { $script = $script.Replace('${var.' + $name + '}', $values[$name]) }
if ($script -match '\$\{var\.[^}]*\}') { throw "Unknown value in the boot script: $($Matches[0])" }

$caddy = [regex]::Match($script, "(?s)<<'EOC'\n(.*?\n)EOC(\n|$)")
if (-not $caddy.Success) { throw 'No Caddyfile found in the boot script' }

$folder = (New-Item -ItemType Directory -Path $OutputPath -Force).FullName
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $folder 'user-data.sh'), $script + "`n", $utf8)
[System.IO.File]::WriteAllText((Join-Path $folder 'Caddyfile'), $caddy.Groups[1].Value, $utf8)
Get-Item (Join-Path $folder 'user-data.sh'), (Join-Path $folder 'Caddyfile')
