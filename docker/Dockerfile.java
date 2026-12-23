FROM eclipse-temurin:25-jre
ARG JAR_FILE
RUN useradd -u 10001 -m app && apt-get update -qq && apt-get install -y -qq --no-install-recommends curl && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY ${JAR_FILE} /app/app.jar
USER 10001
ENV JAVA_OPTS="-XX:MaxRAMPercentage=70"
ENTRYPOINT ["sh","-c","exec java $JAVA_OPTS -jar /app/app.jar"]
