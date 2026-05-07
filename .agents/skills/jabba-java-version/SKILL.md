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

Run:

```powershell
jabba use $TARGET_VERSION
```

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
  [System.Net.WebClient]::new().DownloadString('https://github.com/shyiko/jabba/raw/master/install.ps1')
)
```

Then restart the PowerShell session so the `jabba` shim is on `PATH`.

## Common failure modes

| Symptom | Fix |
|---|---|
| `jabba: command not found` | jabba is not installed; see **Installing jabba** above |
| `unable to find version "X"` from jabba | Run `jabba ls` and use the closest full alias, or `jabba install` the missing version |
| `java -version` still shows old version after `jabba use` | `jabba use` only affects the current session; open a fresh PowerShell window and re-run `jabba use` |
| Gradle still uses wrong JDK | Gradle reads `JAVA_HOME`; jabba sets it automatically, but confirm with `$env:JAVA_HOME` before running Gradle |
| `Set-ExecutionPolicy` error when installing jabba | Run `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` first, then retry the install |
