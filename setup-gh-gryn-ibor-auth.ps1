[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = $PSScriptRoot
$secretsPath = Join-Path $env:USERPROFILE '_grynibor-secrets\.virtual-coworker-secrets.json'
$recordPath = Join-Path $repoRoot '.git'
$gpgWrapper = Join-Path $repoRoot 'scripts\gpg-organization-01.cmd'

if (-not (Test-Path -LiteralPath $recordPath -PathType Container)) {
    throw 'Run this script from a cloned gh-gryn-ibor repository.'
}
if (-not (Test-Path -LiteralPath $secretsPath -PathType Leaf)) {
    throw 'The protected virtual-coworker secrets file is missing.'
}

$data = Get-Content -LiteralPath $secretsPath -Raw | ConvertFrom-Json
$github = $data.accounts.github_organizations.gryniborg.github
$sshPublicKeyPath = [string]$github.ssh_signing_key.public_key_file
if ($github.username -ne 'gh-gryn-ibor' -or
    $github.noreply_email -notmatch '^[0-9]+\+gh-gryn-ibor@users\.noreply\.github\.com$' -or
    $github.ssh_authentication_key.status -ne 'registered_for_authentication' -or
    $github.ssh_signing_key.status -ne 'registered_for_signing' -or
    $github.gpg_signing_key.status -ne 'registered') {
    throw 'The protected account record is not in the expected verified state.'
}
if (-not (Test-Path -LiteralPath $github.ssh_authentication_key.private_key_file -PathType Leaf)) {
    throw 'The protected SSH private key is missing.'
}
if (-not (Test-Path -LiteralPath $sshPublicKeyPath -PathType Leaf)) {
    throw 'The protected SSH signing public key is missing.'
}
if (-not (Test-Path -LiteralPath $github.gpg_signing_key.keyring_path -PathType Container)) {
    throw 'The protected GPG keyring is missing.'
}
if (-not (Test-Path -LiteralPath $gpgWrapper -PathType Leaf)) {
    throw 'The repository GPG wrapper is missing.'
}

$sshFingerprint = [string]((& ssh-keygen -lf $sshPublicKeyPath -E sha256 2>$null | Select-Object -First 1) -split '\s+')[1]
if ($LASTEXITCODE -ne 0 -or $sshFingerprint -ne [string]$github.ssh_signing_key.fingerprint) {
    throw 'The protected SSH signing key does not match the recorded fingerprint.'
}
$publicKeyParts = ([IO.File]::ReadAllText($sshPublicKeyPath)).Trim() -split '\s+'
if ($publicKeyParts.Count -lt 2 -or $publicKeyParts[0] -ne 'ssh-ed25519') {
    throw 'The SSH signing key is not a valid Ed25519 public key.'
}
$allowedSignersPath = Join-Path (Split-Path -Parent $github.ssh_authentication_key.private_key_file) 'allowed_signers'
$principal = [string]$github.noreply_email
$allowedSignerLine = "$principal $($publicKeyParts[0]) $($publicKeyParts[1]) gh-gryn-ibor"
$existingAllowedSigners = @()
if (Test-Path -LiteralPath $allowedSignersPath -PathType Leaf) {
    $existingAllowedSigners = @(
        [IO.File]::ReadAllLines($allowedSignersPath) |
            Where-Object { $_ -notmatch ('^\s*' + [regex]::Escape($principal) + '\s+') }
    )
}
$allowedSignerLines = @($existingAllowedSigners + $allowedSignerLine)
[IO.File]::WriteAllText(
    $allowedSignersPath,
    ([string]::Join([Environment]::NewLine, $allowedSignerLines) + [Environment]::NewLine),
    [Text.Encoding]::ASCII
)

$fingerprint = [string]$github.gpg_signing_key.fingerprint
$gpg = 'C:\Program Files\Git\usr\bin\gpg.exe'
$cygpath = Join-Path (Split-Path -Parent $gpg) 'cygpath.exe'
$gpgHome = (& $cygpath -u ([string]$github.gpg_signing_key.keyring_path) 2>$null | Select-Object -Last 1).Trim()
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($gpgHome)) {
    throw 'The protected GPG keyring path could not be resolved.'
}
$keyRows = @(& $gpg --homedir $gpgHome --batch --with-colons --list-secret-keys $fingerprint 2>$null)
if ($LASTEXITCODE -ne 0) {
    throw 'The expected local GPG signing key is not available.'
}
$null = Get-Command node.exe -ErrorAction Stop
$testDirectory = Join-Path $env:TEMP ('gh-gryn-ibor-gpg-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $testDirectory
$dataPath = Join-Path $testDirectory 'probe.txt'
$signaturePath = "$dataPath.asc"
try {
    [IO.File]::WriteAllText($dataPath, 'gh-gryn-ibor protected GPG signing probe.', [Text.Encoding]::ASCII)
    & $gpgWrapper --batch --detach-sign --local-user $fingerprint --output $signaturePath $dataPath
    if ($LASTEXITCODE -ne 0) {
        throw 'The protected GPG wrapper could not sign the local probe.'
    }
    $null = & $gpg --homedir $gpgHome --batch --verify $signaturePath $dataPath 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw 'The local GPG signing probe did not verify.'
    }
} finally {
    Remove-Item -LiteralPath $testDirectory -Recurse -Force -ErrorAction SilentlyContinue
}

$configValues = [ordered]@{
    'user.name' = 'gh-gryn-ibor'
    'user.email' = [string]$github.noreply_email
    'user.signingkey' = $sshPublicKeyPath
    'gpg.format' = 'ssh'
    'gpg.program' = $gpgWrapper
    'gpg.ssh.allowedSignersFile' = $allowedSignersPath
    'commit.gpgsign' = 'true'
    'tag.gpgsign' = 'true'
}
foreach ($setting in $configValues.GetEnumerator()) {
    & git -C $repoRoot config --local $setting.Key $setting.Value
    if ($LASTEXITCODE -ne 0) {
        throw "Git configuration failed for $($setting.Key)."
    }
}

Write-Output 'Local Git identity and SSH signing configuration verified; the protected GPG signing key also passed its local probe.'
