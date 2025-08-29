ARG VELOCITY_VERSION=latest
ARG VELOCITY_BUILD=latest
ARG JAVA_MAJOR=21
ARG DL_USER_AGENT="velocity-docker"

FROM alpine AS downloader
ARG VELOCITY_VERSION
ARG VELOCITY_BUILD
ARG DL_USER_AGENT
RUN apk add --no-cache curl jq ca-certificates && update-ca-certificates
RUN set -eux; \
    PROJECT="velocity"; \
    API_BASE="https://fill.papermc.io/v3/projects/${PROJECT}"; \
    VERSION="${VELOCITY_VERSION}"; \
    if [ "${VERSION}" = "latest" ]; then \
      VERSION="$(curl -fsSL -H "User-Agent: ${DL_USER_AGENT}" "${API_BASE}" \
        | jq -r '.versions | to_entries[0] | .value[0]')"; \
    fi; \
    BUILDS_JSON="$(curl -fsSL -H "User-Agent: ${DL_USER_AGENT}" "${API_BASE}/versions/${VERSION}/builds")"; \
    if [ "${VELOCITY_BUILD}" = "latest" ]; then \
      URL="$(printf '%s' "$BUILDS_JSON" \
        | jq -r 'first(.[] | select(.channel == "RECOMMENDED") | .downloads["server:default"].url) // \
                 first(.[] | select(.channel == "STABLE")      | .downloads["server:default"].url) // \
                 first(.[] |                                     .downloads["server:default"].url) // \
                 first(.[] |                                     .downloads.application.url) // empty')"; \
      test -n "$URL" && [ "$URL" != "null" ]; \
    else \
      URL="$(printf '%s' "$BUILDS_JSON" \
        | jq -r ".[] | select(.id == (${VELOCITY_BUILD}|tonumber)) | .downloads[\"server:default\"].url // .downloads.application.url")"; \
      test -n "$URL" && [ "$URL" != "null" ]; \
    fi; \
    mkdir -p /opt/velocity; \
    curl -fSL -H "User-Agent: ${DL_USER_AGENT}" -o "/opt/velocity/velocity-proxy.jar" "$URL"; \
    echo "${VERSION}" > /opt/velocity/VERSION; \
    echo "$URL" > /opt/velocity/SOURCE_URL

FROM alpine
ARG JAVA_MAJOR
RUN apk add --no-cache "openjdk${JAVA_MAJOR}" && mkdir -p /usr/local/bin
COPY --from=downloader /opt/velocity /opt/velocity
COPY ./start.sh /usr/local/bin/start-velocity
RUN chmod ugo=rx /usr/local/bin/start-velocity
WORKDIR /data
EXPOSE 25565/tcp
ENTRYPOINT ["/usr/local/bin/start-velocity"]
