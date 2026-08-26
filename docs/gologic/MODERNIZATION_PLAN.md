# Modernization Plan

**Project:** demo-agent-modernization-java (RealWorld "Conduit" API — Spring Boot + MyBatis + DGS GraphQL)
**Source assessment:** `docs/gologic/MODERNIZATION_ASSESSMENT.md`
**Generated:** 2026-08-26

---

## Summary

This plan migrates the application from **Java 11 / Spring Boot 2.6.3** to **Java 25 (LTS) / Spring Boot 4.1.x**, a two-major-version jump that crosses the Jakarta EE namespace boundary. Verification against the official Spring Boot 4 documentation (via the find-docs skill against `/spring-projects/spring-boot`) confirms Spring Boot 4.0+ requires **at least Java 17** and is compatible **up to and including Java 26**, and requires **Spring Framework 7.x**, **Servlet 6.1 / Tomcat 11.0.x**, and **Jakarta EE 11**; Java 25 LTS is therefore comfortably inside the supported range. The Discovery assessment additionally **empirically confirmed** that the build does not compile on any modern JDK today because of a Lombok/javac incompatibility (`NoSuchFieldError: JCTree$JCImport`), so the Lombok pin is a mandatory prerequisite for the Java upgrade step itself, not a separate step.

The work is sequenced as: **(1)** an isolated Java 25 runtime upgrade (Lombok pin + JDK/Gradle toolchain only, no framework changes), followed by **(2)** parallel-safe, file-scoped steps covering the Jakarta namespace migration, Spring Security DSL rewrite, MyBatis/Flyway/JJWT/RestAssured/Joda-Time dependency upgrades, the DGS GraphQL architectural migration, test-suite modernization (`@MockBean` → `@MockitoBean`, RestAssuredMockMvc 6.x), configuration/secrets hardening, observability additions, and CI/CD pipeline updates. Steps are grouped so that non-overlapping file sets can be delegated in parallel, while steps touching the same files are made strictly sequential and dependency-ordered.

---

## Steps

### Phase 0 — Isolated Java Upgrade (must complete first, single agent, no other work mixed in)

#### Step 1: Upgrade Java runtime to 25 and unblock compilation on a modern JDK
- **Description:** Pin Lombok to a version compatible with modern `javac` (≥1.18.40, target 1.18.46) — the empirically confirmed hard blocker — and raise the Java language/toolchain version to 25 across the build. Upgrade the Gradle wrapper to a version capable of loading a Java 25 toolchain (9.7.1) as a prerequisite for the runtime bump only; do **not** touch the Spring Boot plugin version, dependency versions, or any application code in this step. Update `.java-version` accordingly (see `jenv-java-version` / `jabba-java-version` skill for local toolchain switching after the change). Verify the project compiles (`./gradlew compileJava compileTestJava`) on JDK 25 before declaring this step complete — full test pass is not required yet since Spring Boot 2.6.3 will not run correctly on Java 25's module system, but compilation must succeed.
- **Files affected:**
  - `build.gradle` (Lombok version pin, `sourceCompatibility`/`targetCompatibility` or `java.toolchain.languageVersion`, plugin versions left untouched)
  - `.java-version`
  - `gradle/wrapper/gradle-wrapper.properties`
  - `gradlew`, `gradlew.bat` (only if wrapper regeneration touches them)
- **Dependencies:** None (first step).

---

### Phase 1 — Parallel-safe, non-overlapping steps (all depend on Step 1)

#### Step 2: Upgrade Spring Boot platform, Gradle plugins, and core dependency BOM
- **Description:** Bump the `org.springframework.boot` plugin to 4.1.1, `io.spring.dependency-management` to 1.1.7 (or remove in favor of the native Boot 4 BOM platform mechanism), `com.netflix.dgs.codegen` to 8.6.0, and `com.diffplug.spotless` to 8.10.0. Update direct dependency coordinates that are BOM-managed transitively (Spring Web/Security/Framework, Tomcat, Jackson, SnakeYAML, Logback) simply by virtue of the BOM bump — no manual pinning needed for those. Explicitly bump `org.xerial:sqlite-jdbc` to 3.53.4.0 (pinned directly in `build.gradle`, carries an RCE advisory). This step defines the dependency graph that all subsequent steps compile against; it does not migrate GraphQL/DGS starter coordinates (see Step 6) or MyBatis (see Step 3).
- **Files affected:**
  - `build.gradle`
- **Dependencies:** Step 1.

#### Step 3: Migrate MyBatis and Flyway to Boot-4-compatible versions
- **Description:** Bump `mybatis-spring-boot-starter` / `-test` from 2.2.2 to 4.1.0, and `flyway-core` to the Boot-4-BOM-managed version (or explicitly 13.4.0), adding an SQLite-specific Flyway module if the 10+ modularization requires one. Re-validate the `mybatis.*` property keys in `application.properties` against Boot 4 / MyBatis 4 metadata (see Step 9, same file — sequence property edits after this step's dependency change is understood) and confirm the 12 mapper XML files and `DateTimeHandler` custom type handler still resolve correctly against the new starter.
- **Files affected:**
  - `build.gradle` (MyBatis/Flyway coordinates only — coordinate with Step 2 owner if both touch `build.gradle` concurrently; recommend Step 2 lands first, then Step 3 rebases)
  - `src/main/resources/mapper/*.xml` (validation only, edits expected to be minimal/none)
  - `src/main/java/io/spring/infrastructure/mybatis/DateTimeHandler.java`
- **Dependencies:** Step 1. **Sequential with Step 2** (both edit `build.gradle`; Step 2 should land first).

#### Step 4: Jakarta namespace migration (javax.* → jakarta.*)
- **Description:** Replace all `javax.validation.*` and `javax.servlet.*` imports with their `jakarta.*` equivalents across the 20 identified files. Do not touch `javax.crypto.*` in `DefaultJwtService` — that is JDK-provided and correct as-is. This is a mechanical, high-fan-out but low-risk step; it must land before the Spring Security DSL rewrite (Step 5) and the GraphQL exception handler migration (Step 6) since both touch files in this list.
- **Files affected:**
  - `src/main/java/io/spring/api/ArticleApi.java`
  - `src/main/java/io/spring/api/ArticlesApi.java`
  - `src/main/java/io/spring/api/CommentsApi.java`
  - `src/main/java/io/spring/api/CurrentUserApi.java`
  - `src/main/java/io/spring/api/UsersApi.java`
  - `src/main/java/io/spring/api/exception/CustomizeExceptionHandler.java`
  - `src/main/java/io/spring/api/security/JwtTokenFilter.java`
  - `src/main/java/io/spring/application/article/ArticleCommandService.java`
  - `src/main/java/io/spring/application/article/DuplicatedArticleConstraint.java`
  - `src/main/java/io/spring/application/article/DuplicatedArticleValidator.java`
  - `src/main/java/io/spring/application/article/NewArticleParam.java`
  - `src/main/java/io/spring/application/user/DuplicatedEmailConstraint.java`
  - `src/main/java/io/spring/application/user/DuplicatedEmailValidator.java`
  - `src/main/java/io/spring/application/user/DuplicatedUsernameConstraint.java`
  - `src/main/java/io/spring/application/user/DuplicatedUsernameValidator.java`
  - `src/main/java/io/spring/application/user/RegisterParam.java`
  - `src/main/java/io/spring/application/user/UpdateUserParam.java`
  - `src/main/java/io/spring/application/user/UserService.java`
  - `src/main/java/io/spring/graphql/exception/GraphQLCustomizeExceptionHandler.java`
  - `src/main/java/io/spring/graphql/UserMutation.java`
- **Dependencies:** Step 1. Must complete **before** Step 5 and Step 6 (both touch overlapping files: `JwtTokenFilter.java` is shared with Step 5's security config context, and `GraphQLCustomizeExceptionHandler.java` is shared with Step 6).

#### Step 5: Rewrite Spring Security configuration for Spring Security 6/7 DSL
- **Description:** Replace `WebSecurityConfigurerAdapter` (removed) and the `authorizeRequests()`/`antMatchers()`/`.and()` chaining DSL (removed) with a `SecurityFilterChain` `@Bean` using `authorizeHttpRequests()`, `requestMatchers()`, and the lambda DSL. Preserve existing authorization semantics exactly (`permitAll()` on read/`/graphql` endpoints, JWT filter registration) — this is flagged High risk in the assessment because silent semantic drift here changes what is publicly accessible. Verify the rewritten filter chain against the existing REST test suite (Step 8) once available.
- **Files affected:**
  - `src/main/java/io/spring/api/security/WebSecurityConfig.java`
  - `src/main/java/io/spring/api/security/JwtTokenFilter.java` (namespace-clean version from Step 4)
- **Dependencies:** Step 1, Step 4 (must run after Jakarta migration touches `JwtTokenFilter.java`).

#### Step 6: Migrate DGS GraphQL stack to the Spring-GraphQL-based architecture
- **Description:** Replace the standalone `graphql-dgs-spring-boot-starter:4.9.21` with `graphql-dgs-spring-graphql-starter:12.0.1` (layered on `spring-graphql:2.0.5`), and regenerate codegen output using the already-bumped `com.netflix.dgs.codegen` plugin (Step 2, 8.6.0). Update the `DataFetcherExceptionHandler` signature in `GraphQLCustomizeExceptionHandler` (already flagged deprecated by javac pre-migration) to match the DGS 12.x / spring-graphql 2.x API, and re-verify both datafetchers and the schema-to-Java generated-sources pipeline (`build/generated`) compile cleanly. This is an architectural migration, not a version bump — treat generated-sources regeneration as part of this step's verification, not a separate step.
- **Files affected:**
  - `build.gradle` (DGS starter coordinate change — coordinate with Steps 2/3 for `build.gradle` merge ordering; land after both)
  - `src/main/java/io/spring/graphql/exception/GraphQLCustomizeExceptionHandler.java` (namespace-clean version from Step 4)
  - `src/main/java/io/spring/graphql/ArticleDatafetcher.java`
  - `src/main/java/io/spring/graphql/CommentDatafetcher.java`
  - `src/main/java/io/spring/graphql/ArticleMutation.java`
  - `src/main/java/io/spring/graphql/CommentMutation.java`
  - `src/main/java/io/spring/graphql/MeDatafetcher.java`
  - `src/main/java/io/spring/graphql/ProfileDatafetcher.java`
  - `src/main/java/io/spring/graphql/RelationMutation.java`
  - `src/main/java/io/spring/graphql/TagDatafetcher.java`
  - `src/main/java/io/spring/graphql/UserMutation.java` (namespace-clean version from Step 4)
  - `src/main/resources/schema/schema.graphqls` (only if schema-level changes are required by the new codegen major version)
- **Dependencies:** Step 1, Step 2, Step 4 (namespace-clean `GraphQLCustomizeExceptionHandler.java` and `UserMutation.java` required first). **Sequential with Step 2/Step 3** on `build.gradle` — land last among the three `build.gradle` editors.

#### Step 7: Migrate JJWT API usage to 0.13.x
- **Description:** Bump `io.jsonwebtoken:jjwt-api`/`-impl`/`-jackson` from 0.11.2 to 0.13.0 and rewrite `DefaultJwtService` to use the modern API: `Jwts.parser()` (replacing `Jwts.parserBuilder()`), `verifyWith()` (replacing `setSigningKey()`), `parseSignedClaims()` (replacing `parseClaimsJws()`), and `Jwts.SIG.HS512` (replacing `SignatureAlgorithm.HS512`). Authentication correctness depends on this being done precisely — validate against existing auth-flow tests once Step 8 lands.
- **Files affected:**
  - `build.gradle` (JJWT coordinates — independent of the other three `build.gradle` editors' sections; low collision risk but confirm merge)
  - `src/main/java/io/spring/infrastructure/service/DefaultJwtService.java`
- **Dependencies:** Step 1.

#### Step 8: Modernize the test suite (`@MockBean` → `@MockitoBean`, RestAssuredMockMvc 6.x)
- **Description:** Replace all 21 `@MockBean` usages (removed in Spring Boot 4) with `@MockitoBean` across the 9 identified test classes. Bump `io.rest-assured:*` (rest-assured, json-path, xml-path, spring-mock-mvc) from 4.5.1 to 6.0.1 and adapt the 8 test classes using `io.restassured.module.mockmvc` to the updated API surface, which no longer binds to `javax`-era MVC test infrastructure. This step validates Steps 4–7 end-to-end since it is the regression harness; run the full suite (`./gradlew clean test`) as the completion gate for this step.
- **Files affected:**
  - `build.gradle` (rest-assured coordinates)
  - `src/test/java/io/spring/api/ArticleApiTest.java`
  - `src/test/java/io/spring/api/ArticleFavoriteApiTest.java`
  - `src/test/java/io/spring/api/ArticlesApiTest.java`
  - `src/test/java/io/spring/api/CommentsApiTest.java`
  - `src/test/java/io/spring/api/CurrentUserApiTest.java`
  - `src/test/java/io/spring/api/ListArticleApiTest.java`
  - `src/test/java/io/spring/api/ProfileApiTest.java`
  - `src/test/java/io/spring/api/TestWithCurrentUser.java`
  - `src/test/java/io/spring/api/UsersApiTest.java`
  - `src/test/java/io/spring/application/article/ArticleQueryServiceTest.java` (Joda-Time overlap only if Step 10 runs concurrently — see risk note)
  - `src/test/java/io/spring/TestHelper.java` (Joda-Time overlap only if Step 10 runs concurrently — see risk note)
- **Dependencies:** Step 1. Logically depends on Steps 4–7 being functionally complete to produce a green run, but the mechanical `@MockBean`→`@MockitoBean` rename and RestAssured bump can be authored in parallel; **final green-suite verification must wait until Steps 2–7 have all landed.**

#### Step 9: Externalize secrets and harden configuration
- **Description:** Remove the hardcoded JWT signing secret from `application.properties`, replace it with an environment-variable placeholder (`${JWT_SECRET}`), and **rotate the key** (the old value is permanently in git history and must be treated as compromised). Externalize the datasource URL, default image URL, and session-time values using placeholder syntax with sane defaults. Downgrade unconditional MyBatis mapper/read-service DEBUG logging to a profile-gated level. Move `application-test.properties` from `src/main/resources` to `src/test/resources` so the test profile no longer ships inside the production JAR. Re-validate `mybatis.*` and `spring.jackson.deserialization.UNWRAP_ROOT_VALUE` property keys against Boot 4 property metadata (coordinate with Step 3 findings). Remove the vestigial empty `package.json`.
- **Files affected:**
  - `src/main/resources/application.properties`
  - `src/main/resources/application-test.properties` → moved to `src/test/resources/application-test.properties`
  - `package.json` (removal)
- **Dependencies:** Step 1. Should land after Step 3 (MyBatis property-key validation) for accuracy, but does not structurally block or get blocked by other steps.

#### Step 10: Migrate Joda-Time to `java.time` (optional but recommended)
- **Description:** Replace the 19 `org.joda.time` references across the domain model, DTOs, the MyBatis `DateTimeHandler` type handler, the Jackson date serializer, GraphQL datafetchers, and 5 test files with `java.time` equivalents. This is deferrable technical debt (Joda-Time still functions under Java 25/Boot 4) but is the modernization-correct choice; flag any serialization-format/API-contract changes explicitly in the PR description since this touches wire formats.
- **Files affected:**
  - `src/main/java/io/spring/application/data/ArticleData.java`
  - `src/main/java/io/spring/application/data/CommentData.java`
  - `src/main/java/io/spring/application/ArticleQueryService.java`
  - `src/main/java/io/spring/application/CommentQueryService.java`
  - `src/main/java/io/spring/application/DateTimeCursor.java`
  - `src/main/java/io/spring/core/article/Article.java`
  - `src/main/java/io/spring/core/comment/Comment.java`
  - `src/main/java/io/spring/graphql/ArticleDatafetcher.java` (overlaps Step 6 — land after Step 6)
  - `src/main/java/io/spring/graphql/CommentDatafetcher.java` (overlaps Step 6 — land after Step 6)
  - `src/main/java/io/spring/infrastructure/mybatis/readservice/CommentReadService.java` (or equivalent read-service class using Joda-Time)
  - `src/main/java/io/spring/infrastructure/mybatis/DateTimeHandler.java` (overlaps Step 3 — land after Step 3)
  - `src/main/java/io/spring/JacksonCustomizations.java`
  - `src/test/java/io/spring/api/ArticleApiTest.java` (overlaps Step 8 — land after Step 8)
  - `src/test/java/io/spring/api/ArticlesApiTest.java` (overlaps Step 8 — land after Step 8)
  - `src/test/java/io/spring/application/article/ArticleQueryServiceTest.java`
  - `src/test/java/io/spring/TestHelper.java`
- **Dependencies:** Step 1. **Sequential after** Step 3 (`DateTimeHandler.java`), Step 6 (datafetchers), and Step 8 (shared test files). Because of this heavy file overlap with three other steps, treat this as a **late-phase, low-priority cleanup step** rather than a parallel one — schedule it last, or defer to a follow-up iteration.

#### Step 11: Add observability, coverage tooling, and dependency/security scanning
- **Description:** Add Spring Boot Actuator with a health endpoint, enable structured logging (`logging.structured.format.console=ecs` or equivalent), introduce SLF4J logging at key business events (auth failures, article creation, authorization denials in `JwtTokenFilter`), and add a coverage tool (JaCoCo) to establish a measured baseline before/after the migration. This directly addresses the assessment's "zero observability" and "no coverage measurement" findings, both flagged as risks that reduce confidence in the regression net.
- **Files affected:**
  - `build.gradle` (Actuator starter, JaCoCo plugin — coordinate with Steps 2/3/6/7 on `build.gradle` merge)
  - `src/main/resources/application.properties` (Actuator/logging config — coordinate with Step 9)
  - `src/main/java/io/spring/api/security/JwtTokenFilter.java` (add logging — overlaps Step 5, land after)
  - `src/main/java/io/spring/api/exception/CustomizeExceptionHandler.java` (add logging — overlaps Step 4, land after)
- **Dependencies:** Step 1. Recommended after Step 5 (security filter chain stable) and Step 9 (config externalization stable) for cleanest integration, but not a hard compile-time blocker.

#### Step 12: Update CI/CD workflow for Java 25 and modern GitHub Actions
- **Description:** Bump `actions/setup-java` from `@v2` to current major (`@v4`), pin `java-version: '25'` (replacing `'11'`), bump `actions/checkout` (`@v2`→`@v5`) and `actions/cache` (`@v2`→`@v4`). Add `spotlessCheck` enforcement to the pipeline (currently configured but never invoked), add JUnit test-result publishing, add dependency/security scanning (Dependabot config and/or `gradle/actions/dependency-submission`), and add a `bootJar`/artifact-publish step gated on the existing `v*` tag trigger. This step is independent of all application-code steps and can run at any point after Step 1, but should be validated last since it exercises the full, migrated build.
- **Files affected:**
  - `.github/workflows/gradle.yml`
  - `.github/dependabot.yml` (new file, if added)
- **Dependencies:** Step 1 (Java version must match Step 1's target). Functionally independent of Steps 2–11 in terms of file overlap, but final green-CI validation should occur after all other steps have landed.

---

## Suggested Execution Grouping

| Group | Steps | Notes |
|---|---|---|
| **Phase 0 (sequential, solo)** | 1 | Must fully complete and be verified (`compileJava`/`compileTestJava` on JDK 25) before anything else starts. |
| **Phase 1a — `build.gradle` chain (sequential among themselves)** | 2 → 3 → 6 (DGS) → 7 (JJWT) → 11 (Actuator/JaCoCo) | All edit `build.gradle`; land in this order to minimize merge conflicts. Steps 3, 6, 7, 11 also touch non-`build.gradle` files that can be authored in parallel by different agents ahead of their `build.gradle` merge slot. |
| **Phase 1b — parallel, non-overlapping application code** | 4 (Jakarta namespace) | Can start immediately after Step 1; must finish before Steps 5 and 6 touch its files. |
| **Phase 1c — parallel, config/CI** | 9 (secrets/config), 12 (CI workflow) | No file overlap with each other or with Phase 1a/1b; can run fully in parallel with everything except Step 1. |
| **Phase 2 (after Step 4)** | 5 (Security DSL rewrite) | Depends on Step 4's namespace-clean `JwtTokenFilter.java`. |
| **Phase 3 (after Steps 2–7 land)** | 8 (test suite modernization) | Mechanical rename can start early, but green-suite verification gates on all of Phase 1a/1b/2. |
| **Phase 4 (cleanup, last)** | 10 (Joda-Time → java.time) | Heavy overlap with Steps 3, 6, 8; schedule last or defer to a follow-up iteration. |

---

## Edge cases and risks

- **`WebSecurityConfig` semantic drift (Step 5):** Rewriting `antMatchers()`/`authorizeRequests()` to `requestMatchers()`/`authorizeHttpRequests()` can silently change which endpoints are public vs. protected if matcher ordering or path patterns are not preserved exactly. Requires explicit before/after authorization-matrix review, not just "it compiles."
- **`build.gradle` contention:** Steps 2, 3, 6, 7, 9, 11 all touch `build.gradle`. The plan sequences them, but if delegated in parallel, the orchestrator must serialize merges into `build.gradle` regardless of when each agent finishes its non-`build.gradle` work.
- **JWT secret rotation (Step 9):** Removing the hardcoded secret from the current file is necessary but not sufficient — the old value remains in git history and must be treated as permanently compromised; rotation (issuing a new secret) is required, and any previously issued tokens signed with the old secret become invalid, which is expected and correct behavior.
- **DGS 12.x architecture change (Step 6):** This is the single highest-uncertainty step. The `DataFetcherExceptionHandler` signature change and codegen-plugin major-version jump (5.0.6 → 8.6.0) may require schema or generated-code adjustments not fully enumerable from static analysis alone; budget extra verification time and treat generated-sources output as untrusted until a full GraphQL smoke test passes.
- **MyBatis property-key reorganization (Step 3):** The assessment explicitly could not determine which `mybatis.*` keys are deprecated in the 4.x line without running the Spring Boot properties migrator against a Boot 4 build; Step 3 should run the migrator (or equivalent) as part of its own verification rather than assuming current keys are valid.
- **Flyway SQLite module split (Step 3):** Flyway 10+ modularized database-specific support; SQLite may require an additional artifact beyond `flyway-core`. Verify at bump time — the assessment flags this as unconfirmed.
- **Joda-Time overlap (Step 10):** This step touches files claimed by three other steps (3, 6, 8). It is included for completeness per the assessment's recommendation but should be treated as optional/deferrable to avoid blocking the core Java 25/Boot 4 migration; recommend running it as a distinct follow-up PR after the primary migration is verified stable in production.
- **Coverage baseline timing (Step 11):** The assessment recommends establishing a coverage baseline *before* migration begins for maximum value. Since Step 1 must be first and is isolated, consider running JaCoCo instrumentation against the **pre-migration** JDK 11/Boot 2.6.3 codebase as an out-of-band baseline measurement, independent of this plan's step ordering, if a "before" number is desired for comparison.
- **Test suite as both safety net and migration surface:** Step 8 is unusual in that the test suite itself needs modification (`@MockBean` removal, RestAssuredMockMvc API changes) to keep functioning as the regression net for the other steps. There is an inherent chicken-and-egg risk: broken tests during Steps 4–7 could be either genuine regressions or expected fallout from Step 8's own incomplete migration. Recommend running the suite in a tolerant/diagnostic mode during Phase 1–2 and only using it as a hard gate once Step 8 is fully landed.

## Open questions

- Should the Gradle wrapper bump in Step 1 go directly to 9.7.1, or is an intermediate Gradle 8.x stop desired to reduce first-attempt risk? The assessment names 9.7.1 as the current stable target; this plan assumes a direct jump but flags it as worth confirming with the requester.
- Is Joda-Time removal (Step 10) in scope for this migration cycle, or should it be explicitly deferred to a follow-up? Given its heavy file overlap with three other steps, deferring would simplify Phase 1–3 sequencing.
- Should CI (Step 12) run a matrix build (e.g., Java 21 + 25) during the transition, as the assessment suggests, or move directly to a Java-25-only pipeline once Step 1 is verified? This plan assumes direct cutover but notes the matrix option as a lower-risk alternative worth considering.
- Is JWT secret rotation (Step 9) something this delegated Coder agent can perform (generating and committing a new externalized secret reference), or does actual secret **value** rotation require an out-of-band action by the repository owner (e.g., in a secrets manager) that is outside the Coder agent's scope? This plan assumes the Coder agent only externalizes the reference and documents that rotation of the actual secret value is a manual, out-of-band follow-up.
