# Release archive with an installation script

Status: accepted
Date: 2026-12-27

## Context

Other people should be able to install the app. macOS blocks downloaded apps that Apple has not notarized, and notarization needs a paid developer account.

## Options

- An archive with a finished app and an installation script: free and needs no Xcode, but the script has to remove the download mark.
- Notarization: the best experience, 99 dollars a year.
- Source code only: nothing to trust blindly, but every user needs the command line tools.

## Decision

The archive. The README says openly that it is not notarized and how to build the app instead.

## Consequences

The app of a release is signed only locally, so macOS may ask for the notification permission again after an update. With a developer account notarization can be added later without changing the installation.
