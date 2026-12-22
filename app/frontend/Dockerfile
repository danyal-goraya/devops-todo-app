# Stage 1: build the React app
FROM node:22-alpine AS build
WORKDIR /usr/src/app
COPY package.json package-lock.json .npmrc ./
RUN npm ci
COPY . .
RUN npm run build

# Stage 2: serve the static files with Alpine's patched nginx, as a non-root user
FROM alpine:3.23
RUN apk upgrade --no-cache \
 && apk add --no-cache nginx gettext-envsubst \
 && mkdir -p /var/lib/nginx/tmp /var/lib/nginx/logs \
 && chown -R nginx:nginx /var/lib/nginx
COPY nginx.conf /etc/nginx/nginx.conf
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY docker-entrypoint.sh /docker-entrypoint.sh
COPY --from=build /usr/src/app/build /usr/share/nginx/html
ENV BACKEND_URL=http://backend:3000
USER nginx
EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=5 \
  CMD wget -qO- http://127.0.0.1:8080/nginx-health || exit 1

ENTRYPOINT ["/bin/sh", "/docker-entrypoint.sh"]
