---
name: jenv-java-version
description: >
  Switch the local Java version using jenv and keep .java-version in sync.
  Use this skill whenever a Java version upgrade is being applied — after changing
  sourceCompatibility, targetCompatibility, java toolchain, or <java.version> in
  build.gradle or pom.xml.
metadata:
  version: 1.0.0
---

## What this skill does

Sets the project-local Java version via `jenv local`, updates the `.java-version`
file in the project root, and verifies the active JDK matches the target before
any build or test step runs.

## When to use it

- After changing the Java version in `build.gradle` (`sourceCompatibility`, `targetCompatibility`, `java { toolchain { languageVersion } }`)
- After changing `<java.version>` in `pom.xml`
- Whenever `java -version` reports a different major version than the one declared in the build file

## When NOT to use it

- When only library/framework versions are being updated (no JDK change)
- When running in CI (CI sets the JDK via workflow configuration, not jenv)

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

### 3. Activate the version with jenv

Run:

```bash
jenv local TARGET_VERSION
```

If jenv returns an error like `Version "X" not available`:

1. Run `jenv versions` to list installed versions.
2. Find the closest match (e.g. `21.0.2` for target `21`).
3. Retry with the full version string: `jenv local 21.0.2`.
4. If no matching version exists, report the gap and stop — **do not proceed to build**.

### 4. Verify

Run:

```bash
java -version
```

Confirm the output major version matches `TARGET_VERSION`. Example of a passing result:

```
openjdk version "21.0.2" 2024-01-16
```

## Validation — how to know we're done

All three conditions must be true before proceeding:

- [ ] `.java-version` contains `TARGET_VERSION`
- [ ] `jenv local` completed without error
- [ ] `java -version` reports the correct major version

## Common failure modes

| Symptom | Fix |
|---|---|
| `Version "X" not available` from jenv | Run `jenv versions` and use the closest full version string |
| `jenv: command not found` | jenv is not installed; install via `brew install jenv` (macOS) or report to user |
| `java -version` still shows old version after `jenv local` | Shell may not have jenv shims on PATH; run `eval "$(jenv init -)"` or open a new shell |
| `.java-version` updated but gradle still uses wrong JDK | Gradle uses `JAVA_HOME` — ensure jenv sets it: `jenv enable-plugin export` |
