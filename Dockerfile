# NursLab en Railway — imagen del servicio de la app
FROM oven/bun:1 AS base
WORKDIR /app
COPY package.json bun.lock* ./
RUN bun install --frozen-lockfile || bun install
COPY . .
ENV NODE_ENV=production
# Railway inyecta PORT; el servidor escucha en $PORT (server/index.ts)
CMD ["bun", "run", "start"]
