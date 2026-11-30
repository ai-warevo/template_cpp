# Sign a binary with resilient timestamp server fallback.
# Invoked by aw_code_sign_target() from cmake/Windows/CodeSign.cmake.
#
# Args:
#   -SignTool   full path to signtool.exe
#   -CertName   certificate Subject CN in Cert:\CurrentUser\My
#   -File       binary to sign
#   -Servers    comma-separated timestamp server URLs
param(
    [Parameter(Mandatory=$true)][string]$SignTool,
    [Parameter(Mandatory=$true)][string]$CertName,
    [Parameter(Mandatory=$true)][string]$File,
    [string]$Servers = "http://timestamp.digicert.com,http://comodoca.com,http://globalsign.com,http://certum.pl,http://timestamp.acs.microsoft.com"
)

# Split comma-separated servers
$ServerList = $Servers -split ','

$signed = $false
foreach ($server in $ServerList) {
    $server = $server.Trim()
    Write-Host "[template_cpp] Trying timestamp server: $server"
    & $SignTool sign /s MY /n "$CertName" /tr $server /td sha256 /fd SHA256 "$File" 2>$null
    if ($LASTEXITCODE -eq 0) {
        $signed = $true
        break
    }
}

if (-not $signed) {
    Write-Warning '[template_cpp] All timestamp servers failed. Signing locally without timestamp...'
    & $SignTool sign /s MY /n "$CertName" /fd SHA256 "$File"
}

exit $LASTEXITCODE
