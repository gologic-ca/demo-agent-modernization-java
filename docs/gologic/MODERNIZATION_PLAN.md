# Modernization Plan — Spring Boot 2.6.3 → Spring Boot 4.x on Java 25

**GitHub issue:** https://github.com/gologic-ca/demo-agent-modernization-java/issues/7 (not added to a GitHub project: `gh` token lacks `read:project` scope).
**Scope:** upgrade to Spring Boot 4.x / Java 25, plus (approved by the user) externalizing the JWT secret, Actuator, Dockerization and CI hardening. No other new features or refactors. Planning only — no code has been changed.

## Summary

Upgrade the Conduit API (REST + DGS GraphQL, MyBatis, Flyway, SQLite, JWT) from Spring Boot 2.6.3 / Java 11 / Gradle 7.4 to Spring Boot 4.x (Spring Framework 7, Security 7, Jackson 3) on **Java 25**. Because Boot 2 → 4 skips a generation (the Boot docs recommend passing through 3.5.x), the plan uses a **staged path**: Java 17 (intermediate) → Gradle 8.14 → Boot 3.5 (jakarta, Security 6, Framework 6) → Boot 4.x (modular starters, Jackson 3, Security 7) → Gradle 9.x → Java 25. Each stage ends with a green 68-test suite, so failures are attributable to one stage. After the upgrade, the plan externalizes the hardcoded JWT secret, adds Spring Boot Actuator, Dockerizes the app, and hardens CI.

**Approved decisions (from user)**
1. Final Java target is **25**, reached via **17** as intermediate. Step 1 is the isolated 11 → 17 bump (highest JDK that Gradle 7.4/Boot 2.6/old Lombok support). Gradle 8.14 officially supports only up to Java 24 (unable to verify precisely — confirm in Step 13), so a Gradle 9.x wrapper step precedes the isolated 17 → 25 step.
2. Spring Boot **4.x** is approved (4.0.x is the conservative default; assessment: latest 4.0 patch 4.0.10; 4.1/4.2 exist — Coder picks the newest 4.x patch that resolves cleanly with DGS/MyBatis).
3. Replacing Netflix DGS with **Spring for GraphQL** is approved **only if** no Boot 4-compatible DGS exists — a decision step (7a) checks first.
4. Bumping **jjwt** (0.12/0.13, breaking API) is approved if Jackson 3 requires it.
5. Previously out-of-scope items are now in scope: JWT secret externalization, CI hardening (current action versions, Java 25, security scanning, artifacts), Actuator (health/metrics), Dockerization (multi-stage Dockerfile, `.dockerignore`, optional docker-compose).

**Target versions**
- Java: 17 (Step 1) → **25** (Step 14).
- Gradle: 8.14.x (Step 2; satisfies Boot 3.5 and Boot 4 minimum) → 9.x with Java 25 support (Step 13; 9.1+ expected — verify).
- Boot: 3.5.x intermediate, 4.x final.

> Verification note: target docs were **not re-verified** by the planner (assessment data from Maven Central/Spring wiki only; ctx7 not used). Exact versions of DGS, MyBatis starter, REST Assured, Flyway SQLite support and the Spotless/DGS-codegen plugins for each stage are "unable to verify" and must be confirmed by the Coder at the start of the relevant step.

## Steps

### Step 1 — Java 11 → 17 (intermediate; ISOLATED, single agent, no other work)
- Outcome: project compiles, tests and runs on Java 17; nothing else changes (no Boot/Gradle/dependency bumps). Java 17 is an intermediate target; the final bump to 25 is Step 14.
- Files: `build.gradle` (`sourceCompatibility`/`targetCompatibility` only), `.java-version`, `.github/workflows/gradle.yml` (JDK version only).
- Use the `jabba-java-version` / `jenv-java-version` skill to switch local JDK.
- Dependencies: none (first step).
- Gate: `gradlew clean test` 68/68 on JDK 17.

### Step 2 — Gradle wrapper 7.4 → 8.14.x and build-plugin compatibility
- Outcome: build runs on Gradle 8.14.x; `io.spring.dependency-management`, DGS Codegen and Spotless plugins bumped only as far as needed (still Boot 2.6.3); Gradle 8 deprecations fixed (e.g. `sourceCompatibility` → keep or toolchain, `tasks` idioms).
- Files: `gradle/wrapper/gradle-wrapper.properties`, `gradle/wrapper/gradle-wrapper.jar`, `gradlew`, `gradlew.bat`, `build.gradle` (plugins block / task config only).
- Dependencies: Step 1.
- Gate: 68/68 tests.

### Step 3 — Build file: Boot 2.6.3 → 3.5.x and dependency alignment
- Outcome: `build.gradle` targets Boot 3.5.x with compatible versions: `mybatis-spring-boot-starter(+test)` 3.0.x, a DGS version compatible with Boot 3.5 (and matching codegen plugin), REST Assured 5.x, Lombok/Flyway/SQLite as Boot-managed or minimally bumped (Flyway may need `flyway-database-*`/SQLite module — verify). jjwt and joda-time unchanged.
- Files: `build.gradle`, `src/main/resources/application.properties`, `src/main/resources/application-test.properties` (only renamed/removed Boot 3 property keys).
- Dependencies: Steps 1, 2.
- Note: the build will not compile until Steps 4–6 land; Coder should only validate dependency resolution (`gradlew dependencies`), not tests.

### Step 4 — `javax.*` → `jakarta.*` (excluding security & graphql files)
- Outcome: all `javax.validation/servlet/annotation` imports (~40) and custom constraint validators migrated to `jakarta.*`.
- Files: `src/main/java/io/spring/api/**` (except `api/security/**`), `src/main/java/io/spring/application/**`, `src/main/java/io/spring/core/**`, `src/main/java/io/spring/infrastructure/**`, `src/main/java/io/spring/*.java`, `src/test/java/**` (import-only changes).
- Dependencies: Step 3. Parallel with Steps 5 and 6 (disjoint files).

### Step 5 — Spring Security 6 migration
- Outcome: `WebSecurityConfigurerAdapter` replaced by `SecurityFilterChain` bean; `antMatchers` → `requestMatchers`; `authorizeRequests` → `authorizeHttpRequests`; `JwtTokenFilter` moved to jakarta servlet and still registered before the auth filter; behavior (public/secured routes, 401 semantics, CORS, stateless sessions) unchanged.
- Files: `src/main/java/io/spring/api/security/WebSecurityConfig.java`, `src/main/java/io/spring/api/security/JwtTokenFilter.java`.
- Dependencies: Step 3. Parallel with Steps 4 and 6.

### Step 6 — DGS / GraphQL compatibility on Boot 3.5
- Outcome: GraphQL data fetchers, mutations, exception handler and generated-types usage compile against the new DGS version and codegen output; schema unchanged.
- Files: `src/main/java/io/spring/graphql/**`, `src/main/resources/schema/schema.graphqls` (only if codegen requires), `build.gradle` `generateJava` block only (coordinate: Step 3 owns the rest of `build.gradle`; run after Step 3 commits).
- Dependencies: Step 3. Parallel with Steps 4 and 5.

### Step 7 — Boot 3.5 stabilization: framework 6 behavior + test fixes (GATE)
- Outcome: the whole project compiles and 68/68 tests pass on Boot 3.5. Fix remaining Spring 6 issues: HATEOAS API changes, trailing-slash matching default, `@MockBean`/MockMvc/REST Assured (`spring-mock-mvc`) wiring, MyBatis test slices, Flyway/SQLite startup, `DateTimeHandler`/Joda use, `ErrorResponse`/exception-handler changes.
- Files: `src/main/java/**`, `src/test/java/**`, `src/main/resources/**` (fixes only), `build.gradle` (only if a dependency version needs correction).
- Dependencies: Steps 4, 5, 6 (all complete).
- Gate: `gradlew clean test` 68/68, and app boots (`bootRun` smoke).

### Step 7a — DECISION: Boot 4-compatible DGS or Spring for GraphQL? (research only, no code)
- Outcome: a short written decision in `docs/gologic/GRAPHQL_DECISION.md`: does a released Netflix DGS version (and matching codegen plugin) support Boot 4 / Spring GraphQL 2? If **yes** → keep DGS, record versions. If **no** → record approved fallback: replace DGS with Spring for GraphQL (`spring-boot-starter-graphql`, `@Controller` + `@QueryMapping`/`@MutationMapping`/`@SchemaMapping`/`@BatchMapping`, `GraphQlExceptionHandler`/`DataFetcherExceptionResolver`, and a replacement for DGS codegen types — hand-written types/records or another codegen). Also record whether DGS 4.9.21 → newer was already needed on Boot 3.5 (Step 6 result).
- Files: `docs/gologic/GRAPHQL_DECISION.md` (new). No source changes.
- Dependencies: Step 7. Blocks Steps 8 and 11.
- Verification: use find-docs / DGS release notes / Maven Central; if unverifiable, state "unable to verify" and default to the Spring for GraphQL fallback only after a failed trial resolution in Step 8.

### Step 8 — Build file: Boot 3.5.x → 4.x and dependency alignment
- Outcome: `build.gradle` on Boot 4.x using the **modular starters** (e.g. `spring-boot-starter-webmvc`, `-validation`, `-security`, `-flyway`, `-hateoas`, and the matching `-test` starters such as `spring-boot-starter-webmvc-test`, `-security-test`), MyBatis starter 4.x, GraphQL dependency per the Step 7a decision (Boot 4-compatible DGS + codegen, **or** `spring-boot-starter-graphql` with DGS and its codegen plugin removed), REST Assured 6.x, plus Boot 4 compat for Flyway/SQLite. If jjwt-jackson cannot work with the Jackson 3 classpath, bump jjwt (approved; 0.12/0.13) — the dependency line only; code changes are in Step 9.
- Files: `build.gradle`, `src/main/resources/application.properties`, `src/main/resources/application-test.properties` (property key renames only).
- Dependencies: Steps 7, 7a. Validate dependency resolution only.

### Step 9 — Jackson 2 → Jackson 3
- Outcome: custom Jackson code migrated to `tools.jackson.*` (annotations stay `com.fasterxml.jackson.annotation`); `UNWRAP_ROOT_VALUE` behavior preserved via the Jackson 3 / Boot 4 property or `JsonMapper` customization; JSON output unchanged (date formats, error payload shape).
- Also (approved, conditional): if jjwt must be bumped for Jackson 3, migrate the JWT code to the new jjwt API (`Jwts.builder().subject(..).signWith(key)`, `Jwts.parser().verifyWith(key).build().parseSignedClaims(..)`), preserving token format, expiry and claims so existing tokens/clients still work.
- Files: `src/main/java/io/spring/JacksonCustomizations.java`, `src/main/java/io/spring/api/exception/ErrorResourceSerializer.java`, `src/main/java/io/spring/api/exception/ErrorResource.java`, `src/main/java/io/spring/api/exception/FieldErrorResource.java`, `src/main/java/io/spring/application/data/**` and `application/*.java` only if they import Jackson types, `src/main/java/io/spring/infrastructure/service/DefaultJwtService.java` (jjwt API only, if bumped), `src/main/resources/application.properties` (jackson keys).
- Dependencies: Step 8. Parallel with Steps 10 and 11 (disjoint files; `application.properties` and `DefaultJwtService.java` owned by Step 9 for this phase).

### Step 10 — Spring Security 7 adjustments
- Outcome: security config/filter compile and behave identically under Security 7 (removed deprecated DSL methods, lambda DSL only, path-pattern matcher changes).
- Files: `src/main/java/io/spring/api/security/WebSecurityConfig.java`, `src/main/java/io/spring/api/security/JwtTokenFilter.java` (`DefaultJwtService.java` is owned by Step 9).
- Dependencies: Step 8. Parallel with Steps 9 and 11.

### Step 11 — GraphQL on Boot 4 (DGS, or Spring for GraphQL per Step 7a)
- Outcome: GraphQL layer compiles and works on Boot 4. If DGS is kept: adapt to the Boot 4-compatible DGS/codegen. If Step 7a chose the fallback: migrate data fetchers/mutations/exception handler to Spring for GraphQL annotated controllers, remove all `com.netflix.graphql.dgs` usage and the codegen `generateJava` block. Schema (`schema.graphqls`) and the external GraphQL API (queries, mutations, error shapes, auth context) stay unchanged.
- Files: `src/main/java/io/spring/graphql/**`, `src/main/resources/schema/schema.graphqls` (location may need to move to `graphql/` for Spring GraphQL auto-detection), `build.gradle` `generateJava`/codegen block only (after Step 8), GraphQL-related tests under `src/test/java/**/graphql/**` if any.
- Dependencies: Steps 8, 7a. Parallel with Steps 9 and 10.

### Step 12 — Boot 4 stabilization and test migration (GATE)
- Outcome: project compiles, 68/68 tests pass on Boot 4. Update relocated test auto-config/annotation packages (`@AutoConfigureMockMvc`, `@WebMvcTest`, `@MockBean` → `@MockitoBean`, MyBatis test slice), REST Assured 6 MockMvc wiring, MyBatis/Flyway/SQLite startup, HATEOAS and exception-handler changes.
- Files: `src/test/java/**`, `src/main/java/**` and `src/main/resources/**` (fixes only), `build.gradle` (corrections only).
- Dependencies: Steps 9, 10, 11.

### Step 13 — Gradle wrapper 8.14 → 9.x (prerequisite for Java 25)
- Outcome: build runs on a Gradle 9.x release that officially supports running on Java 25 (9.1+ expected — verify); Gradle 9 removals/deprecations fixed; plugins (Boot, dependency-management, Spotless, codegen if kept) at Gradle 9-compatible versions. Still compiled on Java 17.
- Files: `gradle/wrapper/gradle-wrapper.properties`, `gradle/wrapper/gradle-wrapper.jar`, `gradlew`, `gradlew.bat`, `build.gradle` (plugins/task config only).
- Dependencies: Steps 1, 12.
- Gate: `gradlew clean test` 68/68 on Java 17.

### Step 14 — Java 17 → 25 (final Java target; ISOLATED, single agent, no other work)
- Outcome: project compiles, tests and runs on Java 25; nothing else changes except what is strictly required to compile/run on 25 (Lombok ≥ version supporting JDK 25, google-java-format/Spotless version able to parse/run on 25, bytecode-level library bumps only if a failure proves it necessary). Use `jabba-java-version` / `jenv-java-version` skill to switch the local JDK and keep `.java-version` in sync.
- Files: `build.gradle` (`sourceCompatibility`/`targetCompatibility` or toolchain; Lombok/Spotless pins only if required), `.java-version`, `.github/workflows/gradle.yml` (JDK version only; full CI rework is Step 18).
- Dependencies: Step 13 (wrapper must support Java 25), Step 12.
- Gate: `gradlew clean test` 68/68 on JDK 25; `bootRun` smoke.

### Step 15 — Externalize the JWT secret (in scope)
- Outcome: no signing secret committed. `jwt.secret` read from an environment variable / external config (e.g. `${JWT_SECRET}`), app fails fast with a clear message when missing or too short for the algorithm; `jwt.sessionTime` also overridable (`${JWT_SESSION_TIME:86400}`); tests supply a throwaway test-only secret via `application-test.properties` or test property; `.env.example` and README document it. The old secret must be treated as compromised (exists in git history) — rotation is an operational action noted in README; history rewriting is NOT part of this step.
- Files: `src/main/resources/application.properties`, `src/main/resources/application-test.properties`, `src/main/java/io/spring/infrastructure/service/DefaultJwtService.java` (validation/fail-fast only), `.env.example` (new), `README.md`, `src/test/java/**` (only if tests rely on the literal secret).
- Dependencies: Step 14.
- Gate: tests 68/68; app refuses to start without `JWT_SECRET`, starts and issues/validates tokens with it.

### Step 16 — Spring Boot Actuator (health / metrics) (in scope)
- Outcome: `spring-boot-starter-actuator` added; `health` (with liveness/readiness probes) and `metrics` (optionally `info`) exposed; other endpoints not exposed by default; actuator health endpoints reachable without auth while the rest of the API remains secured, and metrics endpoint not publicly exposed unless explicitly configured. A basic test verifies `/actuator/health` returns UP and public routes/401 behavior elsewhere is unchanged. Micrometer Prometheus registry is optional — not added unless requested.
- Files: `build.gradle` (dependency only), `src/main/resources/application.properties` (`management.*`), `src/main/java/io/spring/api/security/WebSecurityConfig.java` (permit health matchers only), `src/test/java/io/spring/api/**` (new actuator test).
- Dependencies: Step 15 (shares `application.properties`).

### Step 17 — Dockerize (in scope)
- Outcome: multi-stage `Dockerfile` (build stage on a JDK 25 image running `./gradlew bootJar`, runtime stage on a slim JRE 25 image, non-root user, layered/extracted jar or `bootJar` layers, `HEALTHCHECK`/probe using Actuator health, `JWT_SECRET` and DB path supplied at runtime — no secrets baked in); `.dockerignore` (build/, .gradle/, `*.db`, .git, docs, etc.); optionally `docker-compose.yml` (app + named volume for the SQLite file + env var wiring + healthcheck). `README.md` documents build/run. SQLite file path must be configurable (`spring.datasource.url` via env, with a mounted volume).
- Files: `Dockerfile` (new), `.dockerignore` (new), `docker-compose.yml` (new, optional), `src/main/resources/application.properties` (only to make the datasource URL env-overridable, e.g. `${DB_URL:jdbc:sqlite:dev.db}`), `README.md`.
- Dependencies: Steps 14, 15, 16. A `docker-expert` skill exists in the repo and may guide the Coder.
- Gate: `docker build` succeeds and the container reports healthy (if Docker is unavailable in the environment, state "unable to verify" and review statically).

### Step 18 — CI hardening (in scope)
- Outcome: `.github/workflows/gradle.yml` modernized: current major versions of `actions/checkout`, `actions/setup-java` (Temurin/Zulu 25), `gradle/actions/setup-gradle` (replaces manual cache; includes wrapper validation), triggers de-duplicated (push to main + PRs), least-privilege `permissions:`, `./gradlew clean build` (incl. spotlessCheck + tests), test-report and `bootJar` artifacts uploaded via `actions/upload-artifact`; security scanning added: CodeQL workflow (Java), Dependabot config (Gradle, GitHub Actions, Docker), and a dependency-vulnerability check (e.g. dependency-review on PRs and/or OWASP/Trivy scan of the Docker image). Optional job that builds the Docker image. Pin action versions to current majors (SHA pinning optional — note as recommendation). Action versions are "unable to verify" until the Coder checks the latest releases.
- Files: `.github/workflows/gradle.yml`, `.github/workflows/codeql.yml` (new), `.github/dependabot.yml` (new), `.github/workflows/dependency-review.yml` (new, optional), `.github/workflows/docker.yml` (new, optional).
- Dependencies: Steps 14, 17 (Java 25, Dockerfile). Can only be validated by running on GitHub; local validation is YAML lint only.

### Step 19 — Final cleanup and verification
- Outcome: Spotless/google-java-format passes on the final code, no deprecated-API warnings related to the upgrade, `README.md` build/run/config notes updated (Java 25, Gradle, env vars, Docker, Actuator), CI green.
- Files: `build.gradle` (spotless block), `README.md`, formatting-only diffs in `src/**`.
- Dependencies: Steps 15, 16, 17, 18.
- Gate: `gradlew clean spotlessCheck test` green on JDK 25; `bootRun` and Docker smoke: register/login, article CRUD, one GraphQL query, `/actuator/health`.

## Execution Phases (for the Orchestrator)

| Phase | Steps | Mode |
|---|---|---|
| 1 | 1 | single |
| 2 | 2 | single |
| 3 | 3 | single |
| 4 | 4, 5, 6 | parallel (disjoint files; 6 touches only `generateJava` block of build.gradle) |
| 5 | 7 | single (gate) |
| 6 | 7a | single (research/decision, no code) |
| 7 | 8 | single |
| 8 | 9, 10, 11 | parallel (disjoint files) |
| 9 | 12 | single (gate) |
| 10 | 13 | single (Gradle 9) |
| 11 | 14 | single (Java 25, isolated) |
| 12 | 15 | single (JWT secret) |
| 13 | 16 | single (Actuator; shares application.properties/WebSecurityConfig) |
| 14 | 17 | single (Docker) |
| 15 | 18 | single (CI hardening) |
| 16 | 19 | single (final verification) |

Note: Step 1 (Java 17) remains the first, isolated step; the Java 25 bump (Step 14) is likewise isolated and all later steps depend on it.

## Edge cases and risks

- **DGS / Boot 4 compatibility is unverified**: the largest uncertainty. Boot 4 uses Spring GraphQL 2.x; Step 7a decides. Fallback (approved): migrate to Spring for GraphQL, which replaces DGS codegen types and annotations and enlarges Step 11; GraphQL has little test coverage, so manual smoke queries are required.
- **Java 25 toolchain**: Gradle 8.14 does not support running on Java 25 (needs 9.x), and Lombok/google-java-format/Spotless must be new enough; Boot 4 + Java 25 combined with older libs (e.g. sqlite-jdbc native access warnings, MyBatis/ASM bytecode reading of class version 69) may surface runtime failures. Mitigated by isolating Steps 13 and 14.
- **jjwt bump (0.12+)** changes builder/parser APIs; tokens must remain valid/compatible — verify with login/secured-route smoke test.
- **JWT secret**: externalizing breaks local dev/test/CI start-up until env/test property is provided; the committed secret is in git history and must be rotated operationally. Fail-fast must not break the test profile.
- **Actuator security exposure**: exposing more than `health` leaks information; ensure matchers don't open other routes.
- **Docker**: SQLite file in a container needs a volume (data loss otherwise); non-root user needs write access to the volume; Docker may be unavailable to validate in the Coder's environment.
- **CI changes cannot be fully tested locally**; action versions need verification at implementation time; CodeQL/Dependabot require repo settings that may be unavailable.
- **MyBatis starter 4.x / Flyway with SQLite on Boot 4** (Flyway database modules, dedicated `spring-boot-starter-flyway`): unverified; `sqlite-jdbc` 3.36 may need a bump for Flyway.
- **Jackson 3 + jjwt-jackson**: jjwt 0.11.2 uses Jackson 2 internally; both may need to coexist. Bumping jjwt is approved if Jackson 3 forces it (see below).
- **Spring Security 6/7**: easiest area to silently change authorization behavior (matcher semantics, trailing slashes); there are no dedicated JWT filter/security-config tests — Coders should manually smoke-test secured vs. public routes.
- **Test thinness**: GraphQL, security and exception handlers have little coverage; 68 tests are not a full safety net. No coverage tool.
- **`UNWRAP_ROOT_VALUE`** has no direct Jackson 3 property equivalent guaranteed — verify.
- **Parallel phases** share `build.gradle`/`application.properties`; ownership is assigned per step to avoid conflicts.
- **Spotless/google-java-format 6.2.1** may fail on newer sources; fix in Step 2, 14 or 19.
- Shared-file ownership across Steps 15–17 (`application.properties`, `WebSecurityConfig.java`, `README.md`) is handled by running them sequentially.

## Out of scope

- Tracing/OpenTelemetry, structured JSON logging, correlation IDs, Prometheus registry (unless requested).
- Rewriting git history to purge the old JWT secret (rotation only).
- Replacing SQLite as the datastore, Joda-Time removal, JaCoCo/coverage thresholds, deployment/CD pipelines, Kubernetes manifests.
- sqlite-jdbc bump beyond what Flyway/Boot 4/Java 25 require (recommended as a follow-up; CVE status unverified).

## Resolved decisions

1. Java final target 25 (via 17). 2. Boot 4.x approved. 3. DGS → Spring for GraphQL approved if no Boot 4-compatible DGS (Step 7a). 4. jjwt bump approved if needed. 5. Secret externalization, CI hardening, Actuator, Docker are in scope.

## Open questions

1. Exact Boot 4.x minor (4.0.x conservative vs 4.1/4.2) — default to the newest 4.x patch compatible with DGS/MyBatis resolved in Step 8; confirm if the user wants a specific line.
2. Which Gradle 9.x release first supports Java 25 (believed 9.1+; unable to verify).
3. Docker: include `docker-compose.yml` (optional) — default yes, with a volume for SQLite.
4. Which security scanners for CI (default: CodeQL + dependency-review + Dependabot; Trivy for image optional)?
