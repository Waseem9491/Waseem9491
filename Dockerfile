# syntax=docker/dockerfile:1

FROM node:20-slim AS base
WORKDIR /app
# openssl is required by Prisma's query engine on Debian-slim images
RUN apt-get update -y && apt-get install -y --no-install-recommends openssl && rm -rf /var/lib/apt/lists/*

FROM base AS deps
COPY package.json package-lock.json ./
COPY prisma ./prisma
RUN npm ci && npx prisma generate

FROM base AS runner
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY --from=deps /app/prisma ./prisma
COPY package.json ./
COPY src ./src

RUN mkdir -p uploads .tess-cache \
  && addgroup --system --gid 1001 nodejs \
  && adduser --system --uid 1001 expressjs \
  && chown -R expressjs:nodejs /app
USER expressjs

EXPOSE 4000
# Applies pending migrations, then starts the server. Safe to run on every
# boot — Prisma's `migrate deploy` is a no-op when the schema is current.
CMD ["sh", "-c", "npx prisma migrate deploy && node src/index.js"]
