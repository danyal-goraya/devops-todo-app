FROM node:22-alpine

ENV NODE_ENV=production
WORKDIR /usr/src/app

# Dependencies first, so this layer is cached until package*.json changes
# OS security updates
RUN apk upgrade --no-cache

COPY package.json package-lock.json .npmrc ./
# Install dependencies, then remove npm itself: it is not needed to run the app
RUN npm ci --omit=dev \
 && rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx

COPY --chown=node:node . .

# Do not run as root
USER node
EXPOSE 3000

HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=5 \
  CMD wget -qO- http://127.0.0.1:3000/healthz || exit 1

CMD ["node", "server.js"]
