# Security Policy

Ryovx Authenticator protects one-time codes, so security reports are taken seriously.

## Supported versions

Only the latest release receives security fixes.

## Reporting a vulnerability

Do not open a public issue for a vulnerability.

1. Use GitHub private vulnerability reporting: the "Security" tab, then "Report a vulnerability".
2. Or message the maintainer on WhatsApp: https://wa.me/@MsgRyovx

Include the app version, Android version, steps to reproduce and the impact. Do not include real account secrets or real codes. Use dummy accounts.

You can expect an acknowledgement, a fix plan for confirmed issues, and credit in the changelog if you want it.

## Scope

In scope: the app code in this repository, the encrypted vault and `.rac` backup format, the lock and password logic, the accessibility fill feature, the icon fetch feature and the build scripts.

Out of scope: a device that is rooted or already controlled by an attacker, a phone left unlocked with the No-lock mode selected, and social engineering.

## Design notes

See "Security design" in the README for what the app does and does not protect.
