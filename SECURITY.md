# Security Policy

## Supported versions

HomebrewApp currently maintains the latest code on `main`. The repository does
not publish versioned source tags, so security fixes are not backported to older
commits or local builds.

| Version | Supported |
| --- | --- |
| Latest `main` | Yes |
| Older commits and builds | No |

Reports affecting the current distributed app are still welcome. Any fix will
normally be developed against `main`.

## Report a vulnerability

Do not open a public issue or pull request for an undisclosed vulnerability.
Do not include passwords, tokens, private package data, exploit code, or other
sensitive information in public project spaces.

Use GitHub's private vulnerability reporting form:

[Privately report a vulnerability](https://github.com/SlyDen/HomebrewApp/security/advisories/new)

If the form is unavailable, contact the repository owner through their GitHub
profile without disclosing vulnerability details and ask to establish a private
channel.

Please include:

- Affected HomebrewApp version or commit.
- macOS, Homebrew, and Xcode versions when relevant.
- The vulnerable component or workflow.
- Reproduction steps or a minimal proof of concept.
- The potential impact and required attacker capabilities.
- Any suggested mitigation or fix.
- Whether the vulnerability has been disclosed elsewhere.

Reports about command argument validation, shell execution, administrator
authentication, password handling, tap trust, package identity, or sensitive
logging are especially useful. Remove unrelated personal information from logs
and screenshots.

## What to expect

The maintainer will confirm receipt when practical, assess whether the report is
in scope, and coordinate next steps through the private report. Response and fix
times depend on severity, complexity, and maintainer availability.

Please allow a reasonable remediation period before public disclosure. The
maintainer may ask for help validating a fix and will discuss credit with the
reporter before publication.

## Scope and safe research

Test only systems and data you own or are explicitly authorized to test. Do not
disrupt Homebrew infrastructure, third-party taps, package authors, or other
users. Avoid destructive testing and stop if you encounter private data.

General Homebrew defects, package-specific failures, feature requests, and bugs
without a security impact should use the normal issue process described in
[CONTRIBUTING.md](CONTRIBUTING.md).
