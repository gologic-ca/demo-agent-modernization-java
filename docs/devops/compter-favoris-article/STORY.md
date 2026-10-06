# Story — Compter les favoris d'un article

## User story
As an API consumer, I want a dedicated endpoint to retrieve the favorites count of an article, so that I can display or use this number without fetching the full article payload.

## Context
- **Stack:** Java 11, Spring Boot 2.6.3
- **Build tool:** Gradle (wrapper `./gradlew.bat`)
- **Build command (no tests):** `./gradlew.bat build -x test`
- **Test command:** `./gradlew.bat test --tests "io.spring.api.ArticleFavoriteApiTest"`
- **Test frameworks:** JUnit 5, Mockito, RestAssuredMockMvc (`@WebMvcTest`)
- **Impacted areas:** `io.spring.api` (REST controller), existing `ArticleFavoriteApi` endpoint group (`articles/{slug}/favorite`)
- **Patterns to follow:**
  - `src/main/java/io/spring/api/ArticleFavoriteApi.java` — existing favorite/unfavorite endpoints, repository usage, `ResourceNotFoundException` for missing articles
  - `src/main/java/io/spring/infrastructure/mybatis/readservice/ArticleFavoritesReadService.java` — already exposes `int articleFavoriteCount(String articleId)`, reusable as-is
  - `src/test/java/io/spring/api/ArticleFavoriteApiTest.java` — `@WebMvcTest` + `RestAssuredMockMvc` + `@MockBean` test pattern

## Acceptance criteria
- **AC-1** — Given an existing article slug, when `GET /articles/{slug}/favorite/count` is called, then the response is `200 OK` with body `{"favoritesCount": <int>}` equal to the article's current favorite count.
- **AC-2** — Given a slug that does not match any article, when `GET /articles/{slug}/favorite/count` is called, then the response is `404 Not Found`.
- **AC-3** — The endpoint does not require authentication (same as public article read endpoints).

## Development tasks
### T1 — Add a favorites-count endpoint for an article
- **Description:** Expose `GET /articles/{slug}/favorite/count` (nested under the existing `articles/{slug}/favorite` route group, consistent with its sibling POST/DELETE endpoints) returning the favorites count of the article identified by `slug`. Reuse `ArticleRepository.findBySlug` to resolve the article and `ArticleFavoritesReadService.articleFavoriteCount` to compute the count. Return 404 via the existing `ResourceNotFoundException` mechanism when the slug does not resolve.
- **Files:**
  - `src/main/java/io/spring/api/ArticleFavoriteApi.java`
  - `src/test/java/io/spring/api/ArticleFavoriteApiTest.java`
- **Acceptance criteria:** AC-1, AC-2, AC-3
- **Test cases:** TC-1, TC-2
- **Depends on:** —

## Test plan
| ID | Type | Covers | Test file | Scenario |
|---|---|---|---|---|
| TC-1 | unit | AC-1, AC-3 | `src/test/java/io/spring/api/ArticleFavoriteApiTest.java` | Given an existing article with a known favorites count, when `GET /articles/{slug}/favorite/count` is called without auth, then it returns 200 and `favoritesCount` equal to that count |
| TC-2 | unit | AC-2 | `src/test/java/io/spring/api/ArticleFavoriteApiTest.java` | Given a slug with no matching article, when `GET /articles/{slug}/favorite/count` is called, then it returns 404 |

## Out of scope
- Changing the existing `favoritesCount` field already returned inside the full article payload
- GraphQL exposure of this count
- Caching or real-time push of the count

## Open questions
- None
