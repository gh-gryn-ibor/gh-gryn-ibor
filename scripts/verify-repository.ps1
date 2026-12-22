$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$required = @(
    'README.md',
    '.gitignore',
    'LICENSE',
    'docs\architecture.md',
    'setup-gh-gryn-ibor-auth.ps1',
    'scripts\gpg-organization-01.cmd',
    'scripts\gpg-wrapper.mjs',
    'scripts\ssh-signing-organization-01.cmd',
    'scripts\ssh-askpass-organization-01.cmd',
    'scripts\ssh-askpass-organization-01.ps1',
    'tests\Verify-Repository.ps1'
)

foreach ($path in $required) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $path) -PathType Leaf)) {
        throw "Required repository file is missing: $path"
    }
}

$readme = Get-Content -LiteralPath (Join-Path $root 'README.md') -Raw
if (-not $readme.Contains('gh-gryn-ibor') -or
    -not $readme.Contains('docs/architecture.md')) {
    throw 'The README is missing the repository identity or architecture link.'
}

$secretPatterns = @(
    'gh[pousr]_[A-Za-z0-9_]{20,}',
    'github_pat_[A-Za-z0-9_]{20,}',
    '-----BEGIN (?:OPENSSH|RSA|EC|DSA) PRIVATE KEY-----'
)
$files = Get-ChildItem -LiteralPath $root -File -Recurse |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }
foreach ($file in $files) {
    $content = [IO.File]::ReadAllText($file.FullName)
    foreach ($pattern in $secretPatterns) {
        if ([regex]::IsMatch($content, $pattern)) {
            throw "A secret-like value was found in $($file.FullName)."
        }
    }
}

Write-Output 'Repository structure and secret scan passed.'
