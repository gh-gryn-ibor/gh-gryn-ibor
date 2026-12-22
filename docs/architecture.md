# Repository architecture

This repository holds public profile and engineering material. Account authentication remains local and protected.

```mermaid
flowchart LR
    A["Public README and engineering notes"] --> Repo["gh-gryn-ibor/gh-gryn-ibor"]
    C["Repository verification scripts"] --> Repo
    D["Protected local account record"] --> Keys["Local SSH and GPG key stores"]
    Keys --> Auth["SSH authentication"]
    Auth --> Repo
    Keys --> SshSig["SSH-signed commits verified by GitHub"]
    SshSig --> Repo
    G["Local GPG wrapper"] --> H["GPG-signed local commits"]
    D -. "credentials stay local" .-> Never["Never committed"]
```

The protected account record, private keys, passphrases, and access token stay outside this repository. Verification scripts inspect tracked public files without reading or printing secret values.

This repository uses SHA-256 object IDs. GitHub returned an `invalid` verification result for the GPG-signed setup commit, so SSH signatures are used for commits that must appear as verified on GitHub. The GPG signing key remains registered and available locally.
