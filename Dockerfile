# Runtime-only image for ANY of the Spring Boot services in this repo.
# The jar is built beforehand by deployment/build-jars.sh and staged in
# deployment/artifacts/. Build context = the deployment/ directory.
#
#   docker build -f Dockerfile --build-arg JAR_FILE=artifacts/gateway.jar -t istad/gateway:local .
ARG JRE_IMAGE=eclipse-temurin:25-jre
FROM ${JRE_IMAGE}

ARG JAR_FILE
RUN test -n "${JAR_FILE}" || (echo "Pass --build-arg JAR_FILE=artifacts/<service>.jar" && exit 1)

RUN groupadd --gid 10001 app \
 && useradd --uid 10001 --gid app --no-create-home --shell /usr/sbin/nologin app

WORKDIR /app
COPY --chown=10001:10001 ${JAR_FILE} /app/app.jar

USER 10001:10001

# Container-aware heap sizing; override with -e JAVA_OPTS=... if needed.
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError"

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.jar"]
