# Stage 1: build the React app
FROM node:22-alpine AS build
WORKDIR /usr/src/app
COPY package.json package-lock.json .npmrc ./
RUN npm ci
COPY . .
RUN npm run build

# Stage 2: serve the static files with nginx (no Node in the final image)
FROM nginxinc/nginx-unprivileged:1.28-alpine
ENV BACKEND_URL=http://backend:3000
# The nginx image replaces ${BACKEND_URL} in this template at start-up
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /usr/src/app/build /usr/share/nginx/html
EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=5 \
  CMD wget -qO- http://127.0.0.1:8080/nginx-health || exit 1
