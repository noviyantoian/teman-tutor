# syntax=docker/dockerfile:1
# teman-tutor (Next 16, pnpm 9). Build context: root repo.
# NEXT_PUBLIC_* lewat build args (diinline saat build); RESEND_* dsb. lewat env runtime.
FROM node:22-bookworm-slim AS build
RUN corepack enable && corepack prepare pnpm@9.12.1 --activate
WORKDIR /app
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile
COPY . .
ARG NEXT_PUBLIC_SITE_URL=https://teman-tutor.folkastudio.com
ARG NEXT_PUBLIC_SITE_NAME="Teman Tutor"
ARG NEXT_PUBLIC_WA_NUMBER=""
ENV NEXT_TELEMETRY_DISABLED=1 TZ=Asia/Jakarta \
    NEXT_PUBLIC_SITE_URL=${NEXT_PUBLIC_SITE_URL} NEXT_PUBLIC_SITE_NAME=${NEXT_PUBLIC_SITE_NAME} NEXT_PUBLIC_WA_NUMBER=${NEXT_PUBLIC_WA_NUMBER}
# Tanpa prune: next.config.mjs mengimpor @next/bundle-analyzer (devDependency) saat runtime.
RUN pnpm build

FROM node:22-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends tini && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build --chown=node:node /app /app
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 PORT=3001 TZ=Asia/Jakarta
USER node
EXPOSE 3001
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:3001/').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
ENTRYPOINT ["tini", "--"]
CMD ["node_modules/.bin/next", "start", "-p", "3001", "-H", "0.0.0.0"]
