# syntax=docker/dockerfile:1.7

# =============================================================================
# demo-agent-modernization-java
# Multi-stage Dockerfile: Java 25 (LTS) / Spring Boot 4.1.1 / Gradle 9.7.1
# =============================================================================
ARG JAVA_VERSION=25

# -----------------------------------------------------------------------------
# Stage: deps
# Resolve and cache Gradle dependencies separately from source so that
# dependency downloads are only re-run when build files actually change.
# -----------------------------------------------------------------------------
FROM eclipse-temurin:${JAVA_VERSION}-jdk-jammy AS deps
WORKDIR /workspace

COPY gradlew ./gradlew
COPY gradle ./gradle
COPY build.gradle ./build.gradle

# The wrapper script may have CRLF line endings if checked out on Windows;
# normalize to LF so the shebang resolves correctly inside the Linux image.
RUN sed -i 's/\r$//' ./gradlew && chmod +x ./gradlew

# Warm the Gradle dependency cache. This layer is only invalidated when
# gradlew, gradle/ or build.gradle change, keeping subsequent builds fast.
RUN --mount=type=cache,target=/root/.gradle,sharing=locked \
    ./gradlew --no-daemon dependencies || true

# -----------------------------------------------------------------------------
# Stage: build
# Compile and package the Spring Boot fat jar. Tests are skipped here; run
# them in CI as a separate step so image builds stay fast and deterministic.
# -----------------------------------------------------------------------------
FROM deps AS build
WORKDIR /workspace

COPY src ./src

RUN --mount=type=cache,target=/root/.gradle,sharing=locked \
    ./gradlew bootJar -x test --no-daemon \
    && cp build/libs/*.jar /workspace/app.jar

# -----------------------------------------------------------------------------
# Stage: development
# JDK-based image used by docker-compose for local development. Source is
# bind-mounted at runtime; this stage only needs the JDK + Gradle wrapper and
# a warm dependency cache. Runs `bootRun` with the debug agent enabled and
# Gradle continuous build so recompiles happen on file change.
# -----------------------------------------------------------------------------
FROM eclipse-temurin:${JAVA_VERSION}-jdk-jammy AS development
LABEL maintainer="platform-team" \
      description="demo-agent-modernization-java (development)"

# curl is used by docker-compose's HEALTHCHECK/healthcheck probe.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 1001 appgroup \
    && useradd --uid 1001 --gid appgroup --shell /bin/bash --create-home appuser

WORKDIR /workspace
COPY gradlew ./gradlew
COPY gradle ./gradle
COPY build.gradle ./build.gradle
RUN sed -i 's/\r$//' ./gradlew \
    && chmod +x ./gradlew \
    && mkdir -p /home/appuser/.gradle \
    && chown -R appuser:appgroup /workspace /home/appuser/.gradle
# NOTE: mount a named volume at /home/appuser/.gradle in docker-compose
# (see gradle-cache volume) so dependency downloads persist across
# container restarts instead of relying on the build-time cache mount,
# which is not available to a running container.

USER appuser
EXPOSE 8080 5005

ENV JAVA_TOOL_OPTIONS="-Xshare:off" \
    SPRING_PROFILES_ACTIVE=dev

ENTRYPOINT ["./gradlew"]
CMD ["bootRun", "--no-daemon", "--continuous", \
     "-Dorg.gradle.jvmargs=-agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=*:5005"]

# -----------------------------------------------------------------------------
# Stage: production
# Minimal JRE runtime image. No build tools, no shell scripts required to
# start the app, runs as a dedicated non-root user.
# -----------------------------------------------------------------------------
FROM eclipse-temurin:${JAVA_VERSION}-jre-jammy AS production
LABEL maintainer="platform-team" \
      org.opencontainers.image.title="demo-agent-modernization-java" \
      org.opencontainers.image.description="RealWorld-style Spring Boot 4 / Java 25 demo API" \
      org.opencontainers.image.version="0.0.1-SNAPSHOT"

# curl is required for the HEALTHCHECK below; keep it minimal and cleaned up
# in the same layer to avoid leaving apt metadata in the image.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 1001 appgroup \
    && useradd --uid 1001 --gid appgroup --shell /usr/sbin/nologin --no-create-home appuser

WORKDIR /app

COPY --from=build --chown=appuser:appgroup /workspace/app.jar ./app.jar

# Directory for the file-based SQLite database; mounted as a volume at runtime.
RUN mkdir -p /app/data && chown appuser:appgroup /app/data
VOLUME ["/app/data"]

USER appuser

EXPOSE 8080

# JVM reads JAVA_TOOL_OPTIONS automatically, so it can be overridden at
# `docker run` / compose time without breaking exec-form ENTRYPOINT/signal
# handling.
ENV JAVA_TOOL_OPTIONS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0" \
    SPRING_PROFILES_ACTIVE=prod

# NOTE: WebSecurityConfig currently applies `.anyRequest().authenticated()`
# to everything not explicitly permitted, which includes /actuator/health.
# A 401 response therefore still proves the servlet container and Spring
# context are up; treat 200 and 401 as healthy, anything else (000, 5xx) as
# down. Recommended follow-up: permitAll() on /actuator/health in
# WebSecurityConfig so orchestrators can probe it without this workaround.
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl -sS -o /dev/null -w "%{http_code}" http://127.0.0.1:8080/actuator/health | grep -qE "^(200|401)$" || exit 1

ENTRYPOINT ["java", "-jar", "app.jar"]
