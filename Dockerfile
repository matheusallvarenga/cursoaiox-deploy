FROM node:20-alpine AS builder

WORKDIR /app

RUN apk add --no-cache git

RUN git clone --depth 1 https://github.com/DaianaDiMorais-01/CursoAIOX.git .

RUN npm install

RUN npm run build

# Runtime stage
FROM node:20-alpine

WORKDIR /app

ENV NODE_ENV=production

COPY --from=builder /app/package.json ./
RUN npm install --omit=dev

COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/next.config.js ./

# Content directories (read at runtime via fs.readFileSync in lib/lessons.ts)
COPY --from=builder /app/Bootcamp ./Bootcamp
COPY --from=builder /app/Mastery ./Mastery
COPY --from=builder "/app/Básico-Claude-Code" "./Básico-Claude-Code"

RUN addgroup -g 1001 -S nodejs && adduser -S nextjs -u 1001
USER nextjs

EXPOSE 3000

CMD ["npm", "start"]
