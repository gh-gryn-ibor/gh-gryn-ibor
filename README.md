# Grynibor

This public profile repository is maintained by the `gh-gryn-ibor` GitHub account as an engineering workspace for Grynibor.

See [the architecture overview](docs/architecture.md) for how public repository content is separated from local authentication material.

SSH and GPG private keys, passphrases, and access tokens remain in protected local storage and are never committed here. The local SSH signing wrapper reads its passphrase from protected storage only when signing.

This repository uses SHA-256 object IDs. GitHub reports its GPG-signed setup commit as invalid, so Git's configured commit-signing method is the account's registered SSH key. The GPG key remains registered and passes a local signing probe; the GPG wrapper is available for explicit local GPG signing operations.
