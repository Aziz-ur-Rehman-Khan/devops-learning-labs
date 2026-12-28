# syntax=docker/dockerfile:1.7

# ---- deps: install production dependencies only, cached on package*.json ----
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev

# ---- dev: used by `docker compose watch` for live reload ----
FROM deps AS dev
ENV NODE_ENV=development
COPY src ./src
USER 1000:1000
CMD ["node", "--watch", "src/server.js"]

# ---- runtime: small, non-root, no npm cache, health-checked ----
FROM node:22-alpine AS runtime
ENV NODE_ENV=production PORT=3000
# The app never runs npm or yarn in production, so remove them (fewer CVEs for scanners to flag)
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx /opt/yarn* /usr/local/bin/yarn*
WORKDIR /app
COPY --from=deps --chown=node:node /app/node_modules ./node_modules
COPY --chown=node:node package.json ./
COPY --chown=node:node src ./src
COPY --chown=node:node healthcheck.js ./
# uid 1000 is the "node" user that ships with the official image
USER 1000:1000
EXPOSE 3000
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 CMD ["node", "healthcheck.js"]
CMD ["node", "src/server.js"]
