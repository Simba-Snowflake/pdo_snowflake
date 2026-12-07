param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^8\.(4|5)\.\d+$')]
    [string] $Version
)

$ErrorActionPreference = 'Stop'
$phpDirectory = 'C:\tools\php'
$archive = Join-Path $env:RUNNER_TEMP "php-$Version.zip"
# Match the VS17 x64 thread-safe runtime to the extension built by the PHP SDK.
$url = "https://downloads.php.net/~windows/releases/archives/php-$Version-Win32-vs17-x64.zip"
Invoke-WebRequest -Uri $url -OutFile $archive
New-Item -ItemType Directory -Path $phpDirectory -Force | Out-Null
Expand-Archive -Path $archive -DestinationPath $phpDirectory -Force
@"
extension_dir = "$phpDirectory\ext"
extension=openssl
extension=mbstring
date.timezone=UTC
"@ | Set-Content -Path "$phpDirectory\php.ini" -Encoding ascii
$env:PATH = "$phpDirectory;$env:PATH"
$phpDirectory | Out-File -FilePath $env:GITHUB_PATH -Append -Encoding utf8
& "$phpDirectory\php.exe" --version
if ($LASTEXITCODE -ne 0) { throw 'PHP did not start' }
& "$phpDirectory\php.exe" -r 'if (PHP_VERSION !== $argv[1] || !PHP_ZTS || !extension_loaded("PDO") || !extension_loaded("json")) { fwrite(STDERR, "Incorrect PHP runtime or missing PDO/json extension\n"); exit(1); }' $Version
if ($LASTEXITCODE -ne 0) { throw 'PHP runtime validation failed' }
Remove-Item -Path $archive
