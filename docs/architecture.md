# Repository architecture

This repository holds public profile and engineering material. Account authentication remains local and protected.

```mermaid
flowchart LR
    A["Public README and engineering notes"] --> B["gh-gryn-ibor/gh-gryn-ibor"]
    C["Repository verification scripts"] --> B
    D["Protected local account record"] --> E["Local SSH and GPG key stores"]
    E --> B
    D -. "credentials stay local" .-> F["Never committed"]
```

The protected account record, private keys, passphrases, and access token stay outside this repository. Verification scripts inspect tracked public files without reading or printing secret values.
