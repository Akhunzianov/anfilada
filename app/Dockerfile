FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates libglu1-mesa && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch 3.50.0 https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
WORKDIR /src/app
COPY app ./
RUN flutter config --no-analytics && flutter pub get --enforce-lockfile && flutter gen-l10n && dart run build_runner build && flutter build web --release --no-web-resources-cdn --dart-define=ANFILADA_SERVER=same-origin

FROM nginx:1.28-alpine
COPY --from=build /src/app/build/web /usr/share/nginx/html
COPY tools/staging-nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
