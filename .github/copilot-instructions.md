# Copilot Instructions

## Build, Test & Format

```bash
./gradlew bootRun                          # Start the application (port 8080)
./gradlew test                             # Run all tests
./gradlew test --tests "io.spring.api.ArticleApiTest"  # Run a single test class
./gradlew spotlessJavaApply                # Auto-format code (Google Java Format)
./gradlew generateJava                     # Regenerate GraphQL types from schema
```

Tests use an in-memory SQLite database (`application-test.properties` overrides the dev datasource). The dev database `dev.db` is deleted by `./gradlew clean`.

## Architecture

This is a DDD + CQRS Spring Boot application implementing the [RealWorld](https://github.com/gothinkster/realworld) spec. It exposes **both REST and GraphQL** APIs backed by the same domain layer.

### Package Structure

| Package | Role |
|---|---|
| `io.spring.api` | REST controllers (Spring MVC) |
| `io.spring.graphql` | GraphQL datafetchers and mutations (Netflix DGS framework) |
| `io.spring.core` | Domain entities and repository **interfaces** (no infrastructure concerns) |
| `io.spring.application` | CQRS read side: `*QueryService` classes returning rich DTOs. Write side: `*CommandService` classes |
| `io.spring.infrastructure` | MyBatis implementations of core repository interfaces + read services |

### CQRS Split

- **Write side**: `core` defines repository interfaces (`ArticleRepository`, `UserRepository`, etc.). `infrastructure/repository/MyBatis*Repository` implements them using write-only MyBatis mappers.
- **Read side**: `application/*QueryService` classes use `infrastructure/mybatis/readservice/*ReadService` which are backed by separate XML mapper files optimized for joins/projections. These return `application/data/*Data` DTOs, not domain entities.
- API/GraphQL layers receive domain entities or DTOs but never call read-service mappers directly.

### GraphQL

GraphQL types in `io.spring.graphql.types` are **code-generated** at build time from `src/main/resources/schema/schema.graphqls` using the DGS codegen Gradle plugin. Do not edit generated files under `build/generated`. The GraphQL endpoint is available at `/graphql`.

## Key Conventions

### MyBatis Mappers
- Mapper interfaces live in `infrastructure/mybatis/mapper/` (write operations) and `infrastructure/mybatis/readservice/` (read operations).
- XML SQL files live in `src/main/resources/mapper/`. MyBatis is configured with `map-underscore-to-camel-case=true`.
- The type handler `io.spring.infrastructure.mybatis.DateTimeHandler` handles `org.joda.time.DateTime` ↔ SQL conversion. All timestamps in domain entities use Joda-Time `DateTime`, not `java.time`.

### Database Migrations
Schema is managed by Flyway. Migration scripts live in `src/main/resources/db/migration/` named `V{n}__description.sql`.

### Authentication
JWT tokens are passed as `Token <jwt>` in the `Authorization` header (not `Bearer`). The `JwtTokenFilter` in `api/security/` extracts and validates them. `@AuthenticationPrincipal User user` is used in controllers; `user` is `null` for unauthenticated requests (many endpoints allow optional auth).

### Validation
Custom constraint annotations (e.g., `@DuplicatedEmailConstraint`, `@DuplicatedArticleConstraint`) in `application/user/` and `application/article/` delegate to Spring Validator classes and are used on request param POJOs with `@Valid`.

### Testing Patterns
- **API tests**: Use `@WebMvcTest` + `RestAssuredMockMvc`. Extend `TestWithCurrentUser` to get pre-wired JWT mocking and a `user`/`token` fixture. All collaborators are `@MockBean`.
- **Repository/DB tests**: Extend `DbTestBase` which activates `@MybatisTest` with `@ActiveProfiles("test")` (in-memory SQLite). No mocking — tests hit the real mapper SQL.
- `TestHelper` provides factory methods for creating test fixtures.

### Lombok
`@Getter`, `@NoArgsConstructor`, `@AllArgsConstructor`, and `@EqualsAndHashCode(of = {"id"})` are used widely. Domain entities are not `@Data` — they expose no setters and enforce invariants through constructors and dedicated mutator methods.
