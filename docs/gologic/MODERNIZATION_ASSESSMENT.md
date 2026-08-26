# Modernization Assessment

**Project:** demo-agent-modernization-java (RealWorld "Conduit" API — Spring Boot + MyBatis + DGS GraphQL)
**Repository:** gologic-ca/demo-agent-modernization-java
**Generated:** 2026-08-26 08:13 (America/Toronto)
**Assessment scope:** Readiness for migration to **Java 25 (LTS)** and **Spring Boot 4.x**
**Assessed by:** Discovery Agent (automated static + dynamic analysis)

---

## 1. Executive Summary

This is a single-module Gradle/Java 11 application pinned to **Spring Boot 2.6.3 (released January 2022, out of OSS and commercial support)** with an entirely `javax.*` codebase. The runtime, framework, and nearly every direct dependency are 3–4 years stale, and an OSV vulnerability scan of the resolved dependency graph surfaced **multiple CRITICAL and HIGH severity advisories** across Spring Framework/Security, embedded Tomcat 9, Jackson Databind, SnakeYAML, Logback, graphql-java, and the SQLite JDBC driver — this alone makes the upgrade urgent independent of feature goals.

The target (**Java 25 LTS + Spring Boot 4.1.x**) is a **two-major-version jump crossing the Jakarta EE namespace boundary**. The application will not compile after a naive version bump: 22 `javax.validation` / `javax.servlet` imports must move to `jakarta.*`, `WebSecurityConfigurerAdapter` and the `antMatchers()/authorizeRequests()` DSL were removed in Spring Security 6, `@MockBean` (used 21 times across the test suite) was removed in Spring Boot 4, and the DGS GraphQL stack must migrate from the standalone `graphql-dgs-spring-boot-starter` (4.9.21) to the Spring-GraphQL-based DGS 12.x line.

Mitigating factor: the test suite is **healthy and green — 68 tests across 20 classes, 0 failures, 0 skipped** — which gives a usable regression safety net. Countervailing risks: **no coverage tool is configured** (so real coverage is unknown), **a hardcoded JWT signing secret is committed in `application.properties`**, and there is **effectively zero observability** (no Actuator, no metrics, no tracing, no health endpoint, and no application logging framework usage at all).

---

## 2. Technology Stack

| Component | Current Version | Latest LTS | Latest Stable | EOL Status |
|---|---|---|---|---|
| Java (JDK) | **11** (`.java-version`, `sourceCompatibility`/`targetCompatibility` = `11`) | **25.0.4+101 (LTS)** — Adoptium `most_recent_lts: 25` | 26 (non-LTS feature release) | 🔴 Java 11 is in extended/paid maintenance only; superseded by three LTS lines (17, 21, 25) |
| Spring Boot | **2.6.3** | No formal LTS track; current GA line is **4.1.x** | **4.1.1** (4.2.0-M1 in milestone) | 🔴 **EOL** — 2.6.x OSS support ended Nov 2022; commercial support for the entire 2.x line has ended |
| Spring Framework | 5.3.x (transitive via Boot 2.6.3) | n/a | **7.0.9** (7.1.0-M1 milestone) | 🔴 5.3.x OSS support ended |
| Spring Security | 5.6.x (transitive) | n/a | **7.1.1** | 🔴 EOL |
| Servlet API / container | `javax.servlet` 4.0 / Tomcat 9 embedded | n/a | Jakarta Servlet **6.1** / Tomcat **11.0.x** | 🔴 `javax.servlet` namespace is dead-ended; Boot 4 requires Servlet 6.1+ |
| Jakarta EE baseline | Java EE 8 (`javax.*`) | n/a | **Jakarta EE 11** (Validation 3.1.1, Servlet 6.1, Persistence 3.2) | 🔴 Namespace migration mandatory |
| Gradle | **7.4** (wrapper) | n/a | **9.7.1** | 🟡 7.4 cannot run the Spring Boot 4 Gradle plugin or target Java 25 |
| Build plugin: `org.springframework.boot` | 2.6.3 | n/a | 4.1.1 | 🔴 |
| Build plugin: `io.spring.dependency-management` | 1.0.11.RELEASE | n/a | 1.1.7 | 🟡 (largely superseded — Boot 4 favours the Gradle platform/BOM mechanism) |
| Build plugin: `com.netflix.dgs.codegen` | 5.0.6 | n/a | **8.6.0** | 🔴 |
| Build plugin: `com.diffplug.spotless` | 6.2.1 | n/a | **8.10.0** | 🟡 |
| Database | SQLite (file `dev.db`, in-memory for tests) | n/a | n/a | 🟢 |
| Persistence | MyBatis Spring Boot Starter 2.2.2 | n/a | **4.1.0** | 🔴 2.2.x targets Spring Boot 2 only |
| Migrations | Flyway (version-managed by Boot BOM ⇒ 8.4.4) | n/a | **13.4.0** | 🔴 |
| GraphQL | Netflix DGS `graphql-dgs-spring-boot-starter` 4.9.21 | n/a | starter **9.2.2**; **`graphql-dgs-spring-graphql-starter` 12.0.1** (the forward path) | 🔴 Architecture change required |

> **Verification method:** Java LTS status resolved from the Adoptium release API (`available_lts_releases: 8, 11, 17, 21, 25`; `most_recent_lts: 25`). Spring Boot 4 system requirements confirmed via the find-docs skill against `/spring-projects/spring-boot/v4.1.0` — *"Spring Boot 4.0 requires at least Java 17 and is compatible with versions up to and including Java 26; Spring Framework 7.x or above is also required; Tomcat 11.0.x / Servlet 6.1."* All artifact versions resolved from authoritative `maven-metadata.xml` on Maven Central and the Gradle Plugin Portal.

---

## 3. Dependencies Audit

### 3.1 Critical Upgrades (Security / EOL)

These are blocking for the Java 25 / Spring Boot 4 target **and** carry active security advisories.

| Dependency | Current | Recommended (target) | Latest Stable | Risk Level | Notes |
|---|---|---|---|---|---|
| `org.springframework.boot:*` (starters: web, validation, hateoas, security, test) | 2.6.3 (BOM-managed) | **4.1.1** | 4.1.1 | 🔴 High | EOL. OSV: `GHSA-36p3-wjmg-h94x` (CRITICAL, Spring4Shell class), `GHSA-rc42-6c7j-7h5r` (HIGH), `GHSA-wwpq-f5c3-7hvx` (HIGH). Requires Java 17+ baseline. |
| `org.springframework:spring-web` (transitive, 5.3.15) | 5.3.15 | 7.0.9 (via Boot 4 BOM) | 7.0.9 | 🔴 High | OSV: `GHSA-4wrc-f8pq-fpqp` (CRITICAL) + 2 HIGH + 3 MODERATE. |
| `org.springframework:spring-core` (transitive, 5.3.15) | 5.3.15 | 7.0.9 | 7.0.9 | 🔴 High | OSV: `GHSA-jmp9-x22r-554x` (HIGH), `GHSA-659m-px2c-25wj` (LOW). |
| `org.springframework.security:spring-security-web` (transitive, 5.6.1) | 5.6.1 | 7.1.1 (via Boot 4 BOM) | 7.1.1 | 🔴 High | OSV: `GHSA-c4q5-6c82-3qpw`, `GHSA-hh32-7344-cg2f`, `GHSA-mf92-479x-3373` (all CRITICAL) + 2 MODERATE. |
| `org.springframework.security:spring-security-core` (transitive, 5.6.1) | 5.6.1 | 7.1.1 | 7.1.1 | 🔴 High | OSV: `GHSA-hh32-7344-cg2f`, `GHSA-mmmh-wcxm-2wr4` (CRITICAL) + 1 HIGH + 2 MODERATE. |
| `org.springframework.security:spring-security-config` (transitive, 5.6.1) | 5.6.1 | 7.1.1 | 7.1.1 | 🔴 High | OSV: `GHSA-3h6f-g5f3-gc4w` (CRITICAL). |
| `org.apache.tomcat.embed:tomcat-embed-core` (transitive, 9.0.56) | 9.0.56 | Tomcat 11.0.x (via Boot 4 BOM) | Tomcat 11.0.x | 🔴 High | **38 open advisories**, including 5 CRITICAL (`GHSA-5m62-pw8w-7w9f`, `GHSA-83qj-6fr2-vhqg`, `GHSA-h6fc-48rj-7qqh`, `GHSA-r29c-68gh-xp6x`) and 20+ HIGH. Single largest security exposure in the graph. |
| `com.fasterxml.jackson.core:jackson-databind` (transitive, 2.13.1) | 2.13.1 | 2.20.x (via Boot 4 BOM) | Boot-4-managed | 🔴 High | 5 HIGH + 3 MODERATE advisories (`GHSA-57j2-w4cx-62h2`, `GHSA-j3rv-43j4-c7qm`, `GHSA-jjjh-jjxp-wpff`, `GHSA-rgv9-q543-rqg4`, `GHSA-rmj7-2vxq-3g9f`). |
| `org.yaml:snakeyaml` (transitive, 1.29) | 1.29 | 2.x (via Boot 4 BOM) | Boot-4-managed | 🔴 High | `GHSA-mjmj-j48q-9wg2` + `GHSA-3mc7-4q67-w48m` (HIGH) — unsafe deserialization. |
| `ch.qos.logback:logback-classic` (transitive, 1.2.10) | 1.2.10 | 1.5.x (via Boot 4 BOM) | Boot-4-managed | 🔴 High | `GHSA-vmq6-5m68-f53m` (HIGH). |
| `com.graphql-java:graphql-java` (transitive, ~17.3 via DGS 4.9.21) | 17.3 | Pulled by DGS 12.x | via DGS | 🔴 High | 3 HIGH advisories (`GHSA-h9mq-f6q5-6c8m`, `GHSA-p4qx-6w5p-4rj2`, `GHSA-v62j-cxhh-fq22`) — GraphQL DoS/introspection issues. |
| `org.xerial:sqlite-jdbc` | 3.36.0.3 | **3.53.4.0** | 3.53.4.0 | 🔴 High | `GHSA-6phf-6h5g-97j2` (HIGH — remote code execution via JDBC URL). Explicitly pinned in `build.gradle`. |
| `org.mybatis.spring.boot:mybatis-spring-boot-starter` (+ `-test`) | 2.2.2 | **4.1.0** | 4.1.0 | 🔴 High | 2.2.x is Spring-Boot-2-only (`javax.*`). The 4.x line targets Spring Boot 4 / Jakarta. Hard blocker. |
| `com.netflix.graphql.dgs:graphql-dgs-spring-boot-starter` | 4.9.21 | **`com.netflix.graphql.dgs:graphql-dgs-spring-graphql-starter:12.0.1`** | starter 9.2.2 / spring-graphql-starter 12.0.1 | 🔴 High | The legacy standalone starter line tops out at 9.2.2. DGS is now layered on `spring-graphql` (2.0.5); Boot 4 support lives in the `spring-graphql-starter` 12.x artifacts. This is an **architectural migration, not a version bump**. |
| `com.netflix.dgs.codegen` Gradle plugin | 5.0.6 | **8.6.0** | 8.6.0 | 🔴 High | Codegen 8.x is required to emit Jakarta-compatible, DGS-12-compatible types. Generated sources land in `build/generated`. |
| Gradle wrapper | 7.4 | **9.7.1** | 9.7.1 | 🔴 High | Gradle 7.4 predates Java 25 toolchain support and cannot load the Spring Boot 4 plugin. |
| `org.projectlombok:lombok` (BOM-managed, 1.18.22) | 1.18.22 | **1.18.46** | 1.18.46 | 🔴 High | **Empirically confirmed blocker:** building on JDK 21 fails with `NoSuchFieldError: JCTree$JCImport ... qualid`. Lombok must be explicitly pinned to ≥1.18.40 before any JDK bump. |

### 3.2 Recommended Upgrades

| Dependency | Current | Recommended (target) | Latest Stable | Risk Level | Notes |
|---|---|---|---|---|---|
| `org.flywaydb:flyway-core` | BOM-managed (8.4.4) | **13.4.0** (or Boot-4-BOM-managed) | 13.4.0 | 🟡 Medium | No known CVEs, but 5 major versions behind. Flyway 10+ split out database-specific modules; SQLite support may require an additional artifact. Only one migration exists (`V1__create_tables.sql`), so risk is contained. |
| `io.jsonwebtoken:jjwt-api` / `-impl` / `-jackson` | 0.11.2 | **0.13.0** (0.12.x acceptable) | 0.13.0 | 🟡 Medium | No CVE, but the 0.11 API used in `DefaultJwtService` (`Jwts.parserBuilder()`, `setSigningKey()`, `parseClaimsJws()`, `SignatureAlgorithm.HS512`) is **removed/replaced in 0.12+** (`Jwts.parser()`, `verifyWith()`, `parseSignedClaims()`, `Jwts.SIG.HS512`). Code changes required. |
| `io.rest-assured:*` (rest-assured, json-path, xml-path, spring-mock-mvc) | 4.5.1 | **6.0.1** (5.5.x acceptable) | 6.0.1 | 🟡 Medium | RestAssuredMockMvc 4.x binds to `javax`-era Spring MVC test infrastructure and will not work against Spring 7. Used by 8 test classes. |
| `joda-time:joda-time` | 2.10.13 | **2.14.3** — or **remove entirely** in favour of `java.time` | 2.14.3 | 🟡 Medium | 19 source references across domain, DTOs, MyBatis `DateTimeHandler`, Jackson `DateTimeSerializer`, GraphQL datafetchers, and 5 test files. Joda-Time is in maintenance mode and its author recommends `java.time`. Deferring is acceptable; migrating is the modernization-correct choice. |
| `com.diffplug.spotless` | 6.2.1 | **8.10.0** | 8.10.0 | 🟢 Low | `googleJavaFormat()` on Spotless 6.2.1 pulls a GJF version that cannot parse Java 17+ syntax and often fails on modern JDKs due to javac internals access. Bump alongside the JDK. |
| `io.spring.dependency-management` plugin | 1.0.11.RELEASE | 1.1.7, or drop in favour of the Boot 4 BOM platform | 1.1.7 | 🟢 Low | Optional; Spring Boot 4's Gradle plugin manages dependencies natively. |

### 3.3 Up-to-Date Dependencies

| Dependency | Current | Status |
|---|---|---|
| — | — | **None.** Every direct dependency declared in `build.gradle` is at least one major or several minor versions behind its current release. |

---

## 4. Test Coverage Assessment

| Metric | Value |
|---|---|
| Test framework | JUnit 5 (JUnit Platform via `useJUnitPlatform()`) + Spring Boot Test + Mockito + RestAssuredMockMvc + MyBatis Test |
| Command executed | `./gradlew clean test --no-daemon` (with `JAVA_HOME` = Temurin 11.0.31) |
| Test classes | 20 |
| Total tests | **68** |
| Passed | **68** |
| Failed | **0** |
| Errors | **0** |
| Skipped | **0** |
| Aggregate test execution time | ~5.1 s (total build 56 s) |
| Coverage tool | **None detected** — no JaCoCo/Kover plugin in `build.gradle` |
| Coverage % | **Unable to determine** — no coverage tooling configured |
| Test mix | 8 × `@WebMvcTest` (REST slice tests via RestAssuredMockMvc), 2 × `@SpringBootTest`, 1 × `@MybatisTest`, remainder plain unit tests |

**Test Health Verdict**

The suite is **green, fast, and deterministic** — 68/68 passing with nothing skipped, executing in ~5 seconds. That is a genuinely useful regression harness for a migration of this size, and it exercises the three riskiest layers: the REST controllers (`@WebMvcTest` + RestAssuredMockMvc), the MyBatis mapper/SQL layer (`@MybatisTest`), and full context startup (`@SpringBootTest`), which is exactly what a Jakarta namespace migration tends to break first.

However, three caveats materially reduce the confidence this suite provides:

1. **Actual coverage is unknown.** With 93 main-source Java files versus 23 test files and no coverage instrumentation, the 80%/60% sufficiency thresholds cannot be evaluated. Per the assessment rubric this must be treated as **"risky"** until measured — a coverage tool should be added *before* the migration begins so that a baseline exists.
2. **The build only works on JDK 11.** The first test run, using the machine's default `JAVA_HOME` (JDK 21), failed at `:compileJava` with `java.lang.NoSuchFieldError: Class com.sun.tools.javac.tree.JCTree$JCImport does not have member field 'com.sun.tools.javac.tree.JCTree qualid'` — the classic Lombok-vs-modern-javac incompatibility. The suite passes only after pinning to Temurin 11.0.31.
3. **The GraphQL/DGS layer appears thinly covered.** No DGS-specific test slices were found despite `ArticleDatafetcher`, `CommentDatafetcher`, and `GraphQLCustomizeExceptionHandler` being among the components most disrupted by the DGS 4.x → 12.x migration.

Also note: **`@MockBean` is used 21 times** across the test suite. It was deprecated in Spring Boot 3.4 and **removed in Spring Boot 4** in favour of `@MockitoBean` — so the test suite itself is part of the migration surface, not just a passive safety net.

---

## 5. CI/CD Pipeline Assessment

Single workflow detected: `.github/workflows/gradle.yml` ("Java CI"), triggered on push to all branches, `v*` tags, and all pull requests.

| Dimension | Status | Detail |
|---|---|---|
| Build | ✅ | Implicit via `./gradlew clean test` (compiles main + test sources) |
| Test execution | ✅ | `./gradlew clean test` runs the full 68-test suite |
| Test result publishing | ❌ | No JUnit report upload, no annotations, no `actions/upload-artifact` |
| Coverage reporting | ❌ | No coverage step (and no coverage tool to report on) |
| Static analysis / lint | ❌ | Spotless is configured in `build.gradle` but **`spotlessCheck` is never invoked in CI** |
| Security scanning (SAST) | ❌ | No CodeQL, no SonarQube |
| Dependency / SCA scanning | ❌ | No Dependabot config, no `dependency-check`, no `gradle/actions/dependency-submission` |
| Container image build | ❌ | No Dockerfile, docker-compose, or K8s manifest anywhere in the repository |
| Artifact publishing | ❌ | No `bootJar`/`assemble` publish step, no release job — despite the workflow listening for `v*` tags |
| Deployment | ❌ | None |
| Java version pinning | ⚠️ | `actions/setup-java@v2`, `distribution: zulu`, `java-version: '11'` — **this is a hard-coded upgrade touchpoint** |
| Action version hygiene | ⚠️ | `actions/checkout@v2`, `actions/setup-java@v2`, `actions/cache@v2` — all three are **deprecated major versions** running on deprecated Node runtimes; current equivalents are `@v5`/`@v4`/`@v4` |
| Secrets handling | ✅ (by absence) | No secrets are referenced in the workflow |

**Maturity Rating: 🟠 Standard** — build + full test suite execution on every push and PR, but nothing beyond that.

**Pipeline Gaps**

- Java version is hard-coded to `11` in `gradle.yml` and must be bumped to `25` in lockstep with `build.gradle` and `.java-version`; consider a matrix build (e.g. 21 + 25) during the transition.
- All three GitHub Actions are on deprecated major versions and will start emitting Node-runtime deprecation warnings/failures.
- `spotlessCheck` is configured but never enforced — formatting drift can enter `main` undetected.
- No dependency/vulnerability scanning at all, which is precisely how a stack accumulates 5 CRITICAL Tomcat advisories unnoticed. Enabling Dependabot alerts + `gradle/actions/dependency-submission` would give continuous visibility.
- The workflow triggers on `v*` tags but has no release/publish job, so tagging currently does nothing beyond re-running tests.
- No build artifact (`bootJar`) is produced or retained, so nothing is deployable from CI.
- No containerization exists, which limits the ability to pin and validate the Java 25 runtime independently of developer machines.

---

## 6. Configuration Assessment

| File | Finding | Severity |
|---|---|---|
| `src/main/resources/application.properties` | **Hardcoded JWT signing secret committed to source control** — the `jwt.secret` key holds an 88-character base64 HMAC key literal. This is the application's entire authentication trust anchor. It must be externalized (env var / secrets manager) **and rotated**, since it is permanently recorded in git history. | 🔴 High |
| `src/main/resources/application.properties` | Datasource credentials present but empty (`spring.datasource.username=`, `spring.datasource.password=`). Harmless for SQLite today, but the pattern normalizes committing credential keys. | 🟡 Medium |
| `src/main/resources/application.properties` | Non-externalized values: `spring.datasource.url=jdbc:sqlite:dev.db` (hardcoded relative file path), `image.default=https://static.productionready.io/...` (hardcoded external URL), `jwt.sessionTime=86400`. None are environment-overridable via placeholders. | 🟡 Medium |
| `src/main/resources/application.properties` | `logging.level.io.spring.infrastructure.mybatis.readservice.ArticleReadService=DEBUG` and `logging.level.io.spring.infrastructure.mybatis.mapper=DEBUG` — **SQL-level DEBUG logging is enabled unconditionally in the default profile**, which will log query parameters (including user identifiers) in production. | 🟡 Medium |
| `src/main/resources/application-test.properties` | Lives under `src/main/resources` rather than `src/test/resources`, so the test profile ships inside the production JAR. Content itself is benign (`jdbc:sqlite::memory:`). | 🟡 Medium |
| `src/main/resources/application.properties` | `spring.jackson.deserialization.UNWRAP_ROOT_VALUE=true` and the `mybatis.configuration.*` keys should be re-validated against Spring Boot 4 / MyBatis 4 property metadata; several MyBatis starter properties were reorganized in the 3.x/4.x lines. **Deprecated-key status unable to determine** without running the Spring Boot properties migrator against a Boot 4 build. | 🟡 Medium |
| `.gitignore` | `*.db` and `/build/` are ignored (good). **No `.env` handling** — no `.env` entry, no `.env.example` template. | 🟡 Medium |
| Repository-wide | **No secrets-management integration** of any kind: no Vault, no AWS/GCP/Azure secrets provider, no Spring Cloud Config, no Kubernetes Secret references. All configuration is flat, committed properties. | 🔴 High |
| `package.json` | Empty object `{}` — vestigial file with no purpose. | 🟢 Low |

**Configuration Health Summary**

Configuration is entirely file-based and committed, with **zero externalization**. The single most serious finding in this section is the hardcoded JWT signing secret in `application.properties`: anyone with read access to the repository (or its history) can forge authentication tokens for any user. This is a standalone security incident independent of the upgrade, and rotating the key alone is insufficient — the value must also be removed from the active file and sourced from the environment.

Beyond secrets, the configuration is not environment-aware. There is exactly one real profile (`application.properties`) plus a misplaced test profile, no `dev`/`staging`/`prod` separation, and no placeholder syntax (`${DB_URL:jdbc:sqlite:dev.db}`) anywhere. Unconditional DEBUG-level SQL logging compounds this — it is appropriate for the local demo posture this project was written for, and inappropriate for anything else.

For the Spring Boot 4 migration specifically, the property surface is small (16 keys), which is genuinely good news: the blast radius of deprecated-key renames is limited, and the `spring-boot-properties-migrator` can validate the whole set in a single run once the Boot 4 build compiles.

---

## 7. Observability Assessment

| Dimension | Status | Detail |
|---|---|---|
| Logging framework | ⚠️ Framework present, unused by application code | Logback arrives transitively via `spring-boot-starter-web`, but **zero application classes import SLF4J, declare a `Logger`, or use `@Slf4j`** (0 matches across all 93 main-source files). The only log output is Spring/Hikari/MyBatis framework logging. |
| Structured logging (JSON) | ❌ | Default Logback pattern layout, plain text. No `logstash-logback-encoder`, no `logging.structured.format` (a Boot 3.4+/4 native feature that would be available post-upgrade). |
| Log level configuration | ⚠️ | Two hardcoded DEBUG levels in `application.properties`; no per-environment level strategy; no `logback-spring.xml`. |
| Sensitive data in logs | ⚠️ | MyBatis mapper DEBUG logging emits full SQL with bound parameters. |
| Metrics | ❌ | No `spring-boot-starter-actuator`, no Micrometer registry, no Prometheus exporter. |
| Distributed tracing | ❌ | No OpenTelemetry, no Micrometer Tracing, no Sleuth. |
| Correlation IDs | ❌ | No MDC usage anywhere; no request/trace ID propagation into logs. |
| Health checks | ❌ | No Actuator `/health` or `/readiness`/`/liveness` endpoints, and no Docker `HEALTHCHECK` or Kubernetes probes (no container artifacts exist at all). |
| Alerting / dashboards | ❌ | None. |

**Maturity Rating: 🔴 None** — the application has no deliberate observability instrumentation whatsoever. It does not even reach 🟡 Basic, because "logging" here is incidental framework output rather than intentional application logging.

**Observability Gaps**

- **No health endpoint.** There is no way for a load balancer, orchestrator, or uptime monitor to determine whether the application is alive or whether SQLite/Flyway initialized correctly. Adding `spring-boot-starter-actuator` is the single highest-value observability change and is low-risk.
- **No metrics.** No request rates, latencies, error rates, JVM heap/GC, or Hikari connection-pool stats are exposed. Post-upgrade this is a real problem: Java 25 changes GC and JIT behaviour meaningfully versus Java 11, and without JVM metrics there is no way to observe or validate that shift.
- **No tracing and no correlation IDs.** Debugging a failing request across the REST layer, the DGS GraphQL datafetchers, and the MyBatis mappers requires manual log correlation that is impossible today.
- **No application logging.** Business-significant events — authentication failures, article creation, authorization denials in `JwtTokenFilter` — are silent. There is no audit trail.
- **No structured output.** Plain-text logs cannot be reliably ingested/queried by Loki, ELK, Datadog, or CloudWatch Insights.
- **Opportunity:** Spring Boot 4 ships first-class structured logging (`logging.structured.format.console=ecs|logstash|gelf`) and Micrometer Observation/OpenTelemetry integration out of the box — the upgrade is the natural moment to close every gap in this section at once.

---

## 8. Risk Assessment

| Risk | Severity | Description |
|---|---|---|
| Embedded Tomcat 9.0.56 with 38 known advisories | 🔴 High | 5 CRITICAL (`GHSA-5m62-pw8w-7w9f`, `GHSA-83qj-6fr2-vhqg`, `GHSA-h6fc-48rj-7qqh`, `GHSA-r29c-68gh-xp6x`) and 20+ HIGH advisories in the internet-facing servlet container. Remediated only by moving to the Boot 4 / Tomcat 11 baseline. |
| Spring Security 5.6.1 with 4 CRITICAL advisories | 🔴 High | `GHSA-hh32-7344-cg2f`, `GHSA-mmmh-wcxm-2wr4`, `GHSA-c4q5-6c82-3qpw`, `GHSA-mf92-479x-3373`, `GHSA-3h6f-g5f3-gc4w` — authentication/authorization bypass class issues in the component guarding every endpoint. |
| Spring Boot 2.6.3 / Spring Framework 5.3.15 EOL + Spring4Shell-class advisory | 🔴 High | `GHSA-36p3-wjmg-h94x` (CRITICAL) and `GHSA-4wrc-f8pq-fpqp` (CRITICAL). No further security patches will ever be issued for the 2.x line. |
| Hardcoded JWT signing secret in `application.properties` | 🔴 High | The HMAC key that authenticates every user is committed in plaintext and preserved in git history. Enables offline token forgery. Requires rotation, not just relocation. |
| Jackson Databind 2.13.1 / SnakeYAML 1.29 / Logback 1.2.10 deserialization advisories | 🔴 High | 5 HIGH Jackson advisories, `GHSA-mjmj-j48q-9wg2` (SnakeYAML), `GHSA-vmq6-5m68-f53m` (Logback) — all reachable via request-body and configuration parsing paths. |
| `sqlite-jdbc` 3.36.0.3 RCE advisory | 🔴 High | `GHSA-6phf-6h5g-97j2` (HIGH) — remote code execution via crafted JDBC URL. Explicitly pinned, so trivially fixable. |
| `graphql-java` 17.3 advisories | 🔴 High | 3 HIGH advisories affecting the publicly reachable `/graphql` endpoint, which `WebSecurityConfig` explicitly `permitAll()`s. |
| Java 11 runtime is three LTS generations behind | 🔴 High | Java 11 is on paid extended support only. Target Java 25 (`25.0.4+101 LTS`) is a 14-release jump crossing the module-system strong-encapsulation enforcement introduced after Java 16 and the `sun.misc.Unsafe` / security-manager removals of the 17→25 window. |
| `javax.*` → `jakarta.*` namespace migration is mandatory | 🔴 High | 22 `javax.validation` and `javax.servlet` import statements across validators, DTOs, controllers, `JwtTokenFilter`, and `GraphQLCustomizeExceptionHandler`. Spring Boot 4 targets Jakarta EE 11 exclusively — nothing compiles until this is done wholesale. (`javax.crypto.*` in `DefaultJwtService` is JDK-provided and correctly stays as-is.) |
| `WebSecurityConfigurerAdapter` and the legacy Security DSL were removed | 🔴 High | `WebSecurityConfig` extends `WebSecurityConfigurerAdapter` (removed in Spring Security 6) and uses `authorizeRequests()` + 6 `antMatchers()` calls plus the `.and()` chaining style — all removed. Must be rewritten as a `SecurityFilterChain` bean using `authorizeHttpRequests()` + `requestMatchers()` and lambda DSL. **Any error here silently changes authorization semantics**, which is why this is High rather than Medium. |
| DGS GraphQL 4.9.21 → Spring-GraphQL-based DGS 12.x is an architecture change | 🔴 High | The standalone `graphql-dgs-spring-boot-starter` line does not target Boot 4; the forward path is `graphql-dgs-spring-graphql-starter:12.0.1` layered on `spring-graphql:2.0.5`. Combined with the codegen plugin jump 5.0.6 → 8.6.0, this affects the GraphQL schema-to-Java pipeline, `DataFetcherExceptionHandler` signatures (already flagged as deprecated by javac today), and both datafetchers. |
| Lombok 1.18.22 cannot compile on any modern JDK | 🔴 High | **Empirically reproduced:** `./gradlew test` on JDK 21 fails at `:compileJava` with `NoSuchFieldError: JCTree$JCImport ... qualid`. Nothing else in the migration can proceed until Lombok is pinned to ≥1.18.40. |
| No coverage measurement exists | 🟡 Medium | 68 tests pass, but with no JaCoCo/Kover the true coverage of 93 main-source classes is unknown, so the regression net's actual strength cannot be assessed. Per the rubric this must be treated as risky until measured. |
| `@MockBean` removed in Spring Boot 4 | 🟡 Medium | 21 usages across the test suite. Must become `@MockitoBean`. Mechanical but broad. |
| RestAssuredMockMvc 4.5.1 incompatible with Spring 7 | 🟡 Medium | 8 test classes depend on `io.restassured.module.mockmvc`; the 4.x line binds to `javax`-era MVC test infrastructure. Requires a jump to 6.0.1 (or 5.5.x), with its own API changes. |
| JJWT 0.11.2 API removed in 0.12+ | 🟡 Medium | `DefaultJwtService` uses `Jwts.parserBuilder()`, `setSigningKey()`, `parseClaimsJws()`, and `SignatureAlgorithm.HS512` — all replaced in the modern API. Errors here affect authentication correctness. |
| MyBatis starter 2.2.2 is Spring-Boot-2-only | 🟡 Medium | Must move to 4.1.0. The mapper XML layer (12 files) and the custom `DateTimeHandler` type handler should be re-validated; `mybatis.*` property keys may have been reorganized. |
| Gradle 7.4 cannot build the target stack | 🟡 Medium | Must move to Gradle 9.7.1, which brings its own migration surface (configuration cache, removed conventions, `sourceCompatibility` → `java.toolchain` idiom). |
| Flyway 8.4.4 → 13.4.0 is a five-major-version jump | 🟡 Medium | No CVEs, but Flyway 10+ modularized database support; SQLite may now require a separate module. Only one migration file exists, limiting real exposure. |
| Joda-Time in the domain model | 🟡 Medium | 19 references spanning entities, DTOs, the MyBatis type handler, the Jackson serializer, GraphQL datafetchers, and 5 tests. Joda-Time is maintenance-only; `java.time` is the modern answer. Deferrable, but it is technical debt that touches serialization formats — i.e. potential API-contract changes if migrated carelessly. |
| Zero observability | 🟡 Medium | No health endpoint, metrics, tracing, correlation IDs, or application logging. This actively *increases* upgrade risk: after moving to Java 25 and Boot 4 there will be no telemetry to detect regressions in latency, memory, GC behaviour, or error rates. |
| CI has no security or dependency scanning | 🟡 Medium | The workflow builds and tests only. The advisory backlog documented above accumulated invisibly precisely because nothing scans for it. |
| Deprecated GitHub Actions major versions | 🟡 Medium | `checkout@v2`, `setup-java@v2`, `cache@v2` run on deprecated Node runtimes and will eventually fail outright. |
| DEBUG SQL logging enabled by default | 🟡 Medium | MyBatis mapper logging emits SQL with bound parameters in the default profile. |
| Spotless / google-java-format 6.2.1 will break on Java 25 | 🟢 Low | Older google-java-format releases reflectively access javac internals that modern JDKs strongly encapsulate. Bump to Spotless 8.10.0 alongside the JDK. Low impact — formatting only, and `spotlessCheck` is not enforced in CI anyway. |
| `application-test.properties` packaged in the production JAR | 🟢 Low | Located under `src/main/resources` instead of `src/test/resources`. Contents are benign. |
| Empty `package.json` | 🟢 Low | Vestigial file with no dependencies or scripts; safe to remove. |

> **Note on CVE tooling:** the `#validate_cves_for_java` tool specified in the assessment configuration was not available in this environment. CVE data above was obtained instead by querying the **OSV.dev API** (`api.osv.dev/v1/query`, Maven ecosystem) for each direct dependency and for the security-critical transitive dependencies resolved by the Spring Boot 2.6.3 BOM (Spring Framework 5.3.15, Spring Security 5.6.1, Tomcat 9.0.56, Jackson 2.13.1, SnakeYAML 1.29, Logback 1.2.10, graphql-java 17.3). Transitive versions were inferred from the Boot 2.6.3 BOM rather than from a resolved `dependencies` report, so exact patch levels of transitive artifacts should be re-confirmed with `./gradlew dependencies` before remediation. Direct dependencies with **no** known advisories: `mybatis-spring-boot-starter:2.2.2`, `graphql-dgs-spring-boot-starter:4.9.21`, `jjwt-api/impl:0.11.2`, `joda-time:2.10.13`, `rest-assured:4.5.1`, `flyway-core:8.4.4`.

---

## 9. Current State Summary

This project is a well-structured, cleanly layered reference implementation (the RealWorld "Conduit" API) that has simply been frozen in time. The architecture itself is sound — clear separation between `io.spring.api` (REST), `io.spring.application` (query services/DTOs), `io.spring.core` (domain), `io.spring.infrastructure` (MyBatis persistence), and `io.spring.graphql` (DGS datafetchers) — and it is consistently formatted via Spotless with google-java-format. There is nothing structurally wrong that would make modernization architecturally difficult. What is wrong is entirely a matter of age: Spring Boot 2.6.3 and Java 11 were current in early 2022, and every dependency in `build.gradle` has been left at its early-2022 pin since. Not one direct dependency is up to date.

The consequence of that freeze is a substantial security debt that has accumulated silently, because nothing in the pipeline was ever configured to look for it. The resolved dependency graph carries CRITICAL advisories in the servlet container, the security framework, the web framework, and the JSON/YAML parsers — the four components that sit directly on the request path of a publicly reachable API whose `/graphql` and read endpoints are explicitly `permitAll()`. On top of that, the JWT signing secret is committed in plaintext in `application.properties`, meaning the authentication scheme is compromised for anyone with repository history access regardless of dependency versions. These findings are independent of the Java 25 / Spring Boot 4 goal and would justify remediation on their own.

Measured against that specific goal, the gap is a genuine two-major-version migration rather than a version bump, and it is a **hard-blocked** one: the build does not even compile on a modern JDK today (Lombok 1.18.22 fails on JDK 21 with `NoSuchFieldError: JCTree$JCImport`), Gradle 7.4 cannot load the Spring Boot 4 plugin, all 22 `javax.validation`/`javax.servlet` imports must move to `jakarta.*`, `WebSecurityConfig`'s `WebSecurityConfigurerAdapter` + `antMatchers()` DSL was deleted from Spring Security 6, the DGS GraphQL stack must move from a standalone starter to the `spring-graphql`-based DGS 12.x line via a codegen plugin jump of three majors, MyBatis's starter must cross from its Boot-2 line to its Boot-4 line, and the test suite's own 21 `@MockBean` usages and 8 RestAssuredMockMvc classes are themselves part of the migration surface. The confirmed Java 17+ baseline for Spring Boot 4 (verified against the official system-requirements documentation) means Java 25 is comfortably supported — Boot 4 is documented as compatible through Java 26 — so the runtime target is not the constraint; the Jakarta and API-removal boundaries are.

The strongest asset going into this work is the test suite: 68 tests across 20 classes, all passing in about five seconds, covering REST controllers, MyBatis mappers, and full context startup — precisely the layers a Jakarta migration disturbs first. Its value is real but unquantified, since no coverage tool is configured and 93 main-source files are backed by only 23 test files; establishing a coverage baseline before any code is touched would convert that asset from "probably adequate" into something measurable. The weakest asset is observability, which is not merely immature but absent: no Actuator, no metrics, no tracing, no health endpoint, no correlation IDs, and — notably — not a single SLF4J logger declared anywhere in the application. After a jump from Java 11 to Java 25 and from Spring Boot 2 to 4, there would currently be no telemetry whatsoever with which to observe whether the upgraded application behaves correctly under load. The CI pipeline sits at 🟠 Standard — it does build and run the full suite on every push and PR, which is a real foundation — but it pins Java 11 in `gradle.yml`, runs three deprecated action majors, never enforces the Spotless check it has configured, produces no artifact, and performs no security or dependency scanning at all.

---

*This document is an assessment of the current state only. It intentionally contains no migration steps, sequencing, effort estimates, or timelines.*
