---
name: jabba-java-version
description: >
  Switch the local Java version using jabba (Windows) and keep .java-version in sync.
  Use this skill whenever a Java version upgrade is being applied — after changing
  sourceCompatibility, targetCompatibility, java toolchain, or <java.version> in
  build.gradle or pom.xml.
metadata:
  version: 1.0.0
---

## What this skill does

Sets the project-local Java version via `jabba use`, updates the `.java-version`
file in the project root, and verifies the active JDK matches the target before
any build or test step runs.

## When to use it

- After changing the Java version in `build.gradle` (`sourceCompatibility`, `targetCompatibility`, `java { toolchain { languageVersion } }`)
- After changing `<java.version>` in `pom.xml`
- Whenever `java -version` reports a different major version than the one declared in the build file

## When NOT to use it

- When only library/framework versions are being updated (no JDK change)
- When running in CI (CI sets the JDK via workflow configuration, not jabba)
- On macOS/Linux — use the `jenv-java-version` skill instead

## Inputs needed

| Input | Where to find it |
|---|---|
| `TARGET_VERSION` | The new Java major version (e.g. `21`) — read from the updated build file |

## Procedure

### 1. Determine the target version

Read the target Java major version from the build file:

- **Gradle**: `sourceCompatibility`, `targetCompatibility`, or `java { toolchain { languageVersion = JavaLanguageVersion.of(X) } }`
- **Maven**: `<java.version>` property or `<maven.compiler.source>`

Store it as `TARGET_VERSION` (major only, e.g. `21`).

### 2. Update `.java-version`

Write `TARGET_VERSION` to `.java-version` in the project root (overwrite existing content):

```
21
```

Use PowerShell:

```powershell
Set-Content -Path .java-version -Value "21" -NoNewline
```

### 3. Activate the version with jabba

**Non-interactive shells (e.g. CI, agents, scripts) must dot-source `jabba.ps1` first.** `jabba` resolves to `jabba.exe`, a standalone binary that cannot modify its parent process's environment. The PowerShell function that wraps it and actually sets `JAVA_HOME`/`PATH` is defined in `jabba.ps1` and normally loaded via `$PROFILE` — which is skipped in non-interactive sessions. Without this step, `jabba use` appears to succeed but silently has no effect on `JAVA_HOME`.

```powershell
. "$HOME\.jabba\jabba.ps1"
jabba use $TARGET_VERSION
```

In an interactive shell where `$PROFILE` is already loaded, plain `jabba use $TARGET_VERSION` is sufficient.

jabba resolves the major version to the best matching installed alias automatically and sets
`JAVA_HOME` for the current PowerShell session.

If jabba returns an error like `unable to find version "X"`:

1. Run `jabba ls` to list locally installed versions.
2. Find the closest match (e.g. `adopt@1.21.0-0` for target `21`).
3. Retry with the full alias: `jabba use adopt@1.21.0-0`.
4. If no matching version exists, install it first:
   ```powershell
   jabba install adopt@1.21
   jabba use adopt@1.21
   ```
5. If jabba itself is not installed, see **Installing jabba** below.

### 4. Verify

Run:

```powershell
java -version
```

Confirm the output major version matches `TARGET_VERSION`. Example of a passing result:

```
openjdk version "21.0.2" 2024-01-16
OpenJDK Runtime Environment ...
```

## Validation — how to know we're done

All three conditions must be true before proceeding:

- [ ] `.java-version` contains `TARGET_VERSION`
- [ ] `jabba use` completed without error
- [ ] `java -version` reports the correct major version

## Installing jabba

If `jabba` is not found, install it in an **elevated** PowerShell session:

```powershell
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-Expression (
  Invoke-WebRequest https://github.com/Jabba-Team/jabba/raw/main/install.ps1 -UseBasicParsing
).Content
```

Then restart the PowerShell session so the `jabba` shim is on `PATH`.

## Common failure modes

| Symptom | Fix |
|---|---|
| `jabba: command not found` | jabba is not installed; see **Installing jabba** above |
| `unable to find version "X"` from jabba | Run `jabba ls` and use the closest full alias, or `jabba install` the missing version |
| `java -version` still shows old version after `jabba use` | `jabba use` only affects the current session; open a fresh PowerShell window and re-run `jabba use` |
| `jabba use` runs without error but `JAVA_HOME`/`java -version` don't change (non-interactive shell) | `jabba.ps1` was not dot-sourced, so the real `jabba` PowerShell function never loaded — `Get-Command jabba` resolves to `jabba.exe` instead. Run `. "$HOME\.jabba\jabba.ps1"` first, then retry `jabba use $TARGET_VERSION` in the same session |
| A stale system `java` (e.g. Oracle's `javapath` shim) shadows the jabba-managed JDK | Check `Get-Command java -All` — if an entry other than `$HOME\.jabba\jdk\...` comes first, or `java -version` crashes with an access violation, remove/reorder the conflicting entry from the system/user PATH and start a fresh session |
| Gradle still uses wrong JDK | Gradle reads `JAVA_HOME`; jabba sets it automatically, but confirm with `$env:JAVA_HOME` before running Gradle |
| `Set-ExecutionPolicy` error when installing jabba | Run `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` first, then retry the install |
