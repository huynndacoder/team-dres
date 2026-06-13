FROM eclipse-temurin:17-jdk AS build

WORKDIR /dres-src
COPY . .
RUN ./gradlew distTar --no-daemon && \
    mkdir dres-dist && \
    cd dres-dist && \
    tar xf ../backend/build/distributions/dres-dist.tar && \
    chmod +x dres-dist/lib/ffmpeg/ffmpeg dres-dist/lib/ffmpeg/ffprobe

FROM eclipse-temurin:17-jre

RUN mkdir /dres-data
COPY config.json /dres-data/
COPY --from=build /dres-src/dres-dist /

EXPOSE 8080
EXPOSE 8443

ENTRYPOINT ["sh", "-c", "rm -f /dres-data/xd.lck; if [ -t 0 ]; then exec /dres-dist/bin/backend /dres-data/config.json; else exec script -q -c '/dres-dist/bin/backend /dres-data/config.json' /dev/null; fi"]