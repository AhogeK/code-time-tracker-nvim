# Security Policy

## Supported Versions

As this is a personal open-source project, only the latest version is actively supported. Please
ensure you are using the most recent release.

| Version | Supported          |
| ------- | ------------------ |
| 0.6.x   | :white_check_mark: |

## Reporting a Vulnerability

If you discover a security vulnerability within this project, please prioritize reporting it
privately rather than opening a public issue. This allows us to address the vulnerability before it
can be exploited.

### How to Report

Please email **ahogek@gmail.com**.

In your report, please include:

1. The version of the plugin and the Neovim version you are using.
2. A description of the vulnerability.
3. Steps to reproduce the issue (if applicable).

### Response Timeline

We will try to acknowledge your report within 48 hours and will keep you updated on the progress of
the fix.

## Scope

This plugin stores coding-time data locally in the database shared with the JetBrains plugin. When
cloud sync is configured it talks only to a self-hosted
[ctt-server](https://github.com/AhogeK/ctt-server) instance chosen by the user; the sync layer
reaches the server through the system `curl` binary on `PATH`, which is a system tool rather than a
plugin dependency. Without both a configured server URL and a stored API key, no network request is
made. Reports about the backend belong to its own repository.

In scope for this repository:

- Credential handling — the API key must only ever be stored in a local file with owner-only
  permissions and must never be written to logs, statusline or telemetry
- Local data handling — session data must not leave the machine unless sync is explicitly enabled
- Database safety — the plugin must never migrate, alter or drop the schema owned by the JetBrains
  plugin

Out of scope:

- Vulnerabilities in Neovim itself
- Misconfiguration of a user's own ctt-server deployment
- Issues that require an already-compromised local machine
