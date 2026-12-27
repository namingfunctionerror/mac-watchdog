# Signed proof of origin for releases

Status: accepted
Date: 2026-12-27

## Context

The checksum of a release lies next to the archive: whoever replaces one can replace the other. The installation script removes the download mark, so macOS does not check the app either.

## Options

- Checksum only: finds a damaged download, not a replaced one.
- GitHub attestation: free, no key to keep, but the check needs the GitHub command line tool.
- Notarization: checked by macOS itself, 99 dollars a year (ADR 0004).

## Decision

GitHub attestation with `actions/attest`. The pipeline signs the archive before it publishes it.

## Consequences

`gh attestation verify <archive> --repo namingfunctionerror/mac-watchdog` shows whether the pipeline of this repository built the archive. It does not show that the code is harmless, and it does not help against someone who can push a tag. Releases up to 1.2.0 have no attestation. The signature is in a public log with the name of the repository, the workflow and the commit.
