# Modernization Assessment — demo-agent-modernization-java

**Generated:** 2026-11-25
**Project:** demo-agent-modernization-java (RealWorld "Conduit" API — Spring Boot, MyBatis, GraphQL/DGS, SQLite)
**Target under evaluation:** Spring Boot 4

> Version data was gathered on 2026-11-25 from Maven Central metadata, gradle.org and the Spring Boot wiki/lifecycle pages. Items that could not be verified are marked "unable to determine". The find-docs skill (`ctx7`) was not used; web search and Maven Central were used instead.

## 1. Executive Summary

The application is a small, functional Spring Boot 2.6.3 / Java 11 / Gradle 7.4 service with a passing 68-test suite, but the whole toolchain is end-of-life and several security-relevant libraries (Spring Boot 2.6, Spring Security 5.6, jjwt 0.11, sqlite-jdbc 3.36) are years out of date. The gap to Spring Boot 4 is very large (two major generations, `javax`→`jakarta`, Java 11→17+ minimum, Gradle 7→8.14+/9, Spring Security 5→7, Jackson 2→3) and the repository contains a hardcoded JWT secret. Upgrade urgency is high. The project currently does not compile on JDK 21 (old Lombok).

## 2. Technology Stack

| Component | Current Version | Latest LTS | Latest Stable | EOL Status |
|---|---|---|---|---|
| Java (source/target) | 11 (`sourceCompatibility`, `.java-version`, CI) | 25 (LTS; Boot 4 baseline is Java 17+) | 25 | Below Boot 4 minimum (17); Java 11 treated as EOL for this purpose |
| Spring Boot | 2.6.3 | No LTS track. Latest 4.0.x patch: 4.0.10 | 4.2.0 (4.1.3 also released) | **EOL** (2.6 OSS support ended in 2022) |
| Spring Framework (managed) | 5.3.x (via Boot 2.6.3; exact patch not resolved) | n/a | 7.0.x (Boot 4.0 line) | EOL |
| Gradle (wrapper) | 7.4 | n/a (no LTS) | 9.9.2 (8.14.8 maintenance-only; Boot 4 supports 8.14+ and 9.x) | Outdated; below Boot 4 minimum (8.14) |
| io.spring.dependency-management plugin | 1.0.11.RELEASE | unable to determine | unable to determine | Outdated |
| DGS Codegen Gradle plugin | 5.0.6 | unable to determine | unable to determine | Outdated |
| Spotless Gradle plugin | 6.2.1 | unable to determine | unable to determine | Outdated |
| Local JDKs installed | 11.0.31 and 21.0.11 | — | — | Build fails on JDK 21 (see Test section) |
| Servlet / Jakarta baseline | `javax.*` (Servlet 4) | Jakarta EE 11 / Servlet 6.1 required by Boot 4 | — | Namespace migration required |

## 3. Dependencies Audit

Versions managed by Spring Boot's BOM have the Boot-managed version unresolved. The Java CVE validation tool was not available in this environment, so no automated CVE scan was run (see Risk Assessment).

### Critical Upgrades (Security / EOL)

| Dependency | Current | Recommended (LTS) | Latest Stable | Risk Level | Notes |
|---|---|---|---|---|---|
| org.springframework.boot (plugin + starters: web, validation, hateoas, security) | 2.6.3 | No LTS; 4.0.10 (current 4.0 patch) | 4.2.0 | 🔴 High | EOL; Spring Framework 5.3 and Spring Security 5.6 also EOL. Boot docs recommend passing through 3.5.x first. |
| spring-boot-starter-security | 2.6.3-managed (5.6.x) | Security 7.x via Boot 4 | via Boot 4.2.0 | 🔴 High | `WebSecurityConfig` uses removed `WebSecurityConfigurerAdapter` / `antMatchers`; custom `JwtTokenFilter`. |
| io.jsonwebtoken:jjwt-api / impl / jackson | 0.11.2 | unable to determine (no LTS) | 0.13.0 | 🔴 High | Auth-critical library, years old; builder/parser API changed in 0.12+. |
| org.xerial:sqlite-jdbc | 3.36.0.3 | unable to determine | 3.54.1.0 | 🔴 High | Very old bundled native SQLite; CVE status not machine-verified. |
| Java 11 runtime | 11 | 25 (min 17 for Boot 4) | 25 | 🔴 High | Below Boot 4 baseline. |

### Recommended Upgrades

| Dependency | Current | Recommended (LTS) | Latest Stable | Risk Level | Notes |
|---|---|---|---|---|---|
| com.netflix.graphql.dgs:graphql-dgs-spring-boot-starter | 4.9.21 | unable to determine which DGS release targets Boot 4 | 9.2.2 (legacy artifact); 12.1.1 (`graphql-dgs-spring-graphql-starter`) | 🟡 Medium | Many major generations behind; Boot 4 compatibility not verified. Codegen plugin 5.0.6 also affected. |
| org.mybatis.spring.boot:mybatis-spring-boot-starter (+ -test) | 2.2.2 | 4.x line (4.0.0/4.0.1 exist) | 4.1.0 | 🟡 Medium | 2.x targets Boot 2; 4.x needed for Boot 4. Exact compatibility mapping not verified. |
| io.rest-assured (rest-assured, json-path, xml-path, spring-mock-mvc) | 4.5.1 | 6.x | 6.3.0 (7.0.0-RC1 is pre-release) | 🟡 Medium | Test-only; MockMvc integration with Boot 4 needs verification. |
| org.flywaydb:flyway-core | Boot 2.6-managed (8.x) | Boot 4-managed | 13.13.0 | 🟡 Medium | Boot 4 uses a dedicated Flyway starter; SQLite support may need a database module (unable to verify). |
| joda-time | 2.10.13 | unable to determine | 2.15.1 | 🟡 Medium | Legacy library; used in the codebase (`org.joda` imports). |
| Lombok | Boot-managed (1.18.22) | — | 1.18.48 | 🟡 Medium | Current version makes `compileJava` fail on JDK 21. |
| Boot starters (web, validation, hateoas, test) | classic | Boot 4 modular starters | — | 🟡 Medium | Boot 4 modularization; test auto-config packages moved. |
| com.netflix.dgs.codegen plugin | 5.0.6 | unable to determine | unable to determine | 🟡 Medium | |
| com.diffplug.spotless / googleJavaFormat | 6.2.1 | unable to determine | unable to determine | 🟢 Low | Old google-java-format may not parse newer Java syntax. |

### Up-to-Date Dependencies

| Dependency | Current | Recommended (LTS) | Latest Stable | Risk Level | Notes |
|---|---|---|---|---|---|
| None | — | — | — | — | No direct dependency is current. |

## 4. Test Coverage Assessment

| Metric | Value |
|---|---|
| Framework | JUnit 5 (`useJUnitPlatform`), Spring Boot Test, Spring Security Test, MyBatis test starter, REST Assured (MockMvc) |
| Command | `gradlew test` with JDK 11 |
| Total tests | 68 (from XML results) |
| Passed | 68 |
| Failed | 0 |
| Skipped | 0 |
| Execution time | ≈1m41s total build (including compile) |
| Coverage % | No coverage tool detected (no JaCoCo) — unable to determine |
| Coverage tool | None |

On JDK 21, `gradlew test` fails at `:compileJava` with `NoSuchFieldError: JCTree$JCImport.qualid` (Lombok incompatibility). Tests only run on JDK 11.

**Test Health Verdict:** The suite is green (68/68) and spans API (MockMvc), query-service, repository (MyBatis + in-memory SQLite) and domain tests, a reasonable regression net for a framework migration. Coverage is unmeasured, so sufficiency against the 80% / 60% thresholds cannot be stated. By file names alone, there are no dedicated tests for GraphQL data fetchers/mutations, the JWT filter/security config, or exception handlers (not verified by execution). The tests depend on Boot 2-era APIs and REST Assured 4.5.1, so they will need their own migration and are not an unchanged safety net.

## 5. CI/CD Pipeline Assessment

| Dimension | Status | Detail |
|---|---|---|
| Build | ✅ | `.github/workflows/gradle.yml`: `./gradlew clean test` on ubuntu-latest, JDK 11 (Zulu) |
| Test | ✅ | Full suite on push and PR |
| Security scanning | ❌ | No dependency scanning, CodeQL, Dependabot/Renovate |
| Artifacts | ❌ | No artifact build/publish |
| Deployment | ❌ | None |
| Containerization | ❌ | No Dockerfile / compose / Kubernetes manifests |

**Maturity rating:** 🟠 Standard (build + full test suite)

**Pipeline Gaps:**
- Outdated tag-pinned actions: `actions/checkout@v2`, `actions/setup-java@v2`, `actions/cache@v2` (not SHA-pinned).
- Pinned to JDK 11; no matrix for 17/21/25.
- No coverage reporting, security scanning, artifact publishing or deployment.
- Manual Gradle caching instead of `gradle/actions/setup-gradle`; no wrapper validation.
- Triggers on all branch pushes and PRs (duplicate runs).

## 6. Configuration Assessment

| File | Finding | Severity |
|---|---|---|
| `src/main/resources/application.properties` | `jwt.secret` holds a literal signing secret committed to the repo (value not reproduced) | 🔴 High |
| `src/main/resources/application.properties` | `spring.datasource.url=jdbc:sqlite:dev.db` hardcoded relative path; empty username/password keys | 🟡 Medium |
| `src/main/resources/application.properties` | `image.default` hardcoded external URL | 🟡 Medium |
| `src/main/resources/application.properties` | `spring.jackson.deserialization.UNWRAP_ROOT_VALUE=true` — Boot 4 moves to Jackson 3 (`tools.jackson`); custom Jackson code (`JacksonCustomizations`, `ErrorResourceSerializer`) and property namespaces need review | 🟡 Medium |
| `src/main/resources/application.properties` | `logging.level...mapper=DEBUG` set unconditionally (not per profile) | 🟡 Medium |
| `src/main/resources/application.properties` | `jwt.sessionTime=86400` not externalized | 🟢 Low |
| `src/main/resources/application-test.properties` | In-memory SQLite URL — appropriate | 🟢 Low |
| `.gitignore` | `*.db` ignored; `dev.db` exists in working tree (confirm untracked) | 🟢 Low |
| Repo-wide | No `.env`/`.env.example`, no Vault/cloud secrets, no `${...}` env placeholders | 🟡 Medium |
| `build.gradle` | `sourceCompatibility`/`targetCompatibility` rather than a toolchain; old plugin idioms | 🟡 Medium |

**Configuration Health Summary:** Configuration is minimal and entirely file-based. The committed JWT secret is the main finding: anyone with repo access can forge tokens, and the same value applies to every environment. No values are externalized and no production profile exists. Boot 4 will require review of Jackson 3, Flyway and logging property names; no explicitly deprecated Boot 2 keys were otherwise detected.

## 7. Observability Assessment

| Dimension | Status | Detail |
|---|---|---|
| Logging | ✅ | Boot default Logback; levels set in properties |
| Structured logging (JSON) | ❌ | Plain-text console output |
| Metrics | ❌ | No Actuator / Micrometer dependency |
| Tracing | ❌ | No OpenTelemetry / Micrometer Tracing |
| Health checks | ❌ | No Actuator health endpoint; no Docker/K8s probes |
| Correlation IDs | ❌ | No MDC/correlation ID propagation detected |

**Maturity rating:** 🟡 Basic (logging only)

**Observability Gaps:**
- No `spring-boot-starter-actuator`; no health, metrics or readiness endpoints.
- No tracing or correlation IDs.
- Plain-text logs only; DEBUG mapper logging on by default (possible sensitive data in logs, not verified at runtime).
- No per-environment log configuration or alerting.

## 8. Risk Assessment

| Risk | Severity | Description |
|---|---|---|
| EOL Spring Boot 2.6.3 / Framework 5.3 / Security 5.6 | 🔴 | No security patches. No CVE tool run — exact CVE list unable to determine. |
| Hardcoded JWT signing secret in `application.properties` | 🔴 | Token forgery possible; secret exists in version history. |
| Java 11 below Boot 4 baseline (17+) | 🔴 | Runtime upgrade mandatory; JDK 25 is the current LTS. |
| Outdated jjwt 0.11.2 (auth-critical) | 🔴 | 0.13.0 available; breaking API changes from 0.12. |
| Outdated sqlite-jdbc 3.36.0.3 | 🔴 | Far behind 3.54.1.0. |
| `javax.*` → `jakarta.*` (about 40 `javax` imports in `src`) | 🟡 | Mandatory source change. |
| Removed Spring Security APIs (`WebSecurityConfigurerAdapter`, `antMatchers`) in `WebSecurityConfig` | 🟡 | Auth config must be rewritten; high-impact area. |
| Jackson 2 → 3 in Boot 4; custom serializers, `UNWRAP_ROOT_VALUE` | 🟡 | API/package changes to custom Jackson code. |
| DGS 4.9.21 / codegen 5.0.6; Boot 4 compatibility unverified | 🟡 | GraphQL layer is the least certain area. |
| MyBatis starter 2.2.2 → 4.x | 🟡 | Must match the Boot 4-compatible 4.x release. |
| Gradle 7.4 below Boot 4 minimum (8.14+) | 🟡 | Wrapper and plugin changes required. |
| Build fails on JDK 21 (old Lombok) | 🟡 | Only JDK 11 can build today. |
| No coverage tool; GraphQL/security paths likely thinly tested | 🟡 | Migration safety net uncertain. |
| CI: no security scanning, v2 actions, no artifacts | 🟡 | |
| No Actuator/metrics/tracing/health | 🟡 | Limited visibility to validate post-migration behavior. |
| Non-externalized configuration | 🟡 | DB path and URLs hardcoded. |
| SQLite as primary datastore | 🟡 | File-based DB; Flyway SQLite support in current Flyway needs verification. |
| Joda-Time usage | 🟢 | Legacy but functional. |
| Spotless / google-java-format 6.2.1 | 🟢 | May not support newer language features. |

## 9. Current State Summary

The project is a compact layered application (REST + GraphQL, MyBatis persistence, JWT auth) with a passing 68-test suite on its declared JDK 11. It builds only on JDK 11; building on the installed JDK 21 fails because of an outdated Lombok. The test suite is its strongest asset, but coverage is unmeasured and the tests depend on Boot 2-era APIs.

Every significant dependency is behind: Spring Boot 2.6.3 (EOL) versus 4.0.10 / 4.2.0, Gradle 7.4 versus 9.9.2, Java 11 versus a 17+ baseline (25 is the current LTS), jjwt 0.11.2 versus 0.13.0, DGS 4.9.21 versus 12.1.1, MyBatis starter 2.2.2 versus 4.1.0. Spring Boot has no LTS track, so the 4.x line is the target. The migration crosses two major Boot generations, the `javax`→`jakarta` rename, Spring Security's DSL rewrite and Jackson 3, with the DGS and MyBatis integrations carrying the least-verified compatibility.

Operationally the project is thin: a hardcoded JWT secret, no externalized configuration, no container packaging, no security scanning, and logging-only observability. As a demo-scale codebase the volume of code to touch is modest, but the stack is far enough behind that it is high-risk and urgent from a security standpoint. Not verified: automated CVE results, exact Boot-managed library versions, Boot 4 compatibility of DGS/MyBatis/REST Assured releases, and latest versions of the Spotless, DGS Codegen and dependency-management plugins.
