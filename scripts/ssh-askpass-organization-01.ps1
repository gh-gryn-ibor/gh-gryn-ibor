$ErrorActionPreference = 'Stop'
$secretsPath = Join-Path $env:USERPROFILE '_grynibor-secrets\.virtual-coworker-secrets.json'
try {
    $raw = [IO.File]::ReadAllText($secretsPath)
    try {
        $data = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
    } finally {
        $raw = $null
    }
    $passphrase = [string]$data.accounts.github_organizations.gryniborg.github.ssh_authentication_key.passphrase
    if ([string]::IsNullOrEmpty($passphrase)) {
        throw 'missing passphrase'
    }
    [Console]::Out.Write($passphrase)
    $passphrase = $null
} catch {
    [Console]::Error.WriteLine('Could not read the protected SSH passphrase.')
    exit 1
}
