# Build context: a folder holding app.jar (the Jenkinsfile prepares it)
FROM eclipse-temurin:25-jre
RUN useradd --system --uid 10001 app
WORKDIR /app
COPY app.jar app.jar
USER 10001
EXPOSE 8088 50051
ENTRYPOINT ["java","-XX:MaxRAMPercentage=75","-jar","app.jar"]
