FROM node:20-alpine AS builder

WORKDIR /app

RUN apk add --no-cache git

RUN git clone --depth 1 https://github.com/DaianaDiMorais-01/CursoAIOX.git .

# Patch next.config.js to use standalone output (required for proper Docker deployment)
RUN sed -i 's/const nextConfig = {/const nextConfig = {\n  output: "standalone",/' next.config.js

RUN npm install

RUN npm run build

# Runtime stage - use standalone output
FROM node:20-alpine

WORKDIR /app

ENV NODE_ENV=production

# Standalone output includes all necessary dependencies
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

# Content directories (read at runtime via fs.readFileSync in lib/lessons.ts)
COPY --from=builder /app/Bootcamp ./Bootcamp
COPY --from=builder /app/Mastery ./Mastery
COPY --from=builder "/app/Básico-Claude-Code" "./Básico-Claude-Code"

RUN addgroup -g 1001 -S nodejs && adduser -S nextjs -u 1001
USER nextjs

EXPOSE 3000

ENV HOSTNAME="0.0.0.0"
ENV PORT=3000

CMD ["node", "server.js"]
