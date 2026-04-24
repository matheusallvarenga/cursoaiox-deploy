FROM node:20-alpine AS builder

WORKDIR /app

RUN apk add --no-cache git

RUN git clone --depth 1 https://github.com/DaianaDiMorais-01/CursoAIOX.git .

# Patch next.config.js to use standalone output
RUN sed -i 's/const nextConfig = {/const nextConfig = {\n  output: "standalone",/' next.config.js

# Fix: Create NavFix component that forces traditional page navigation
# The Next.js App Router client-side router fails to initialize in Docker
RUN printf "'use client';\nimport { useEffect } from 'react';\nexport function NavFix() {\n  useEffect(() => {\n    const handler = (e: MouseEvent) => {\n      const a = (e.target as HTMLElement).closest('a[href]') as HTMLAnchorElement | null;\n      if (a && a.href && a.href.startsWith(window.location.origin)) {\n        e.preventDefault();\n        e.stopPropagation();\n        window.location.href = a.href;\n      }\n    };\n    document.addEventListener('click', handler, true);\n    return () => document.removeEventListener('click', handler, true);\n  }, []);\n  return null;\n}\n" > app/NavFix.tsx

# Inject NavFix import and component into layout.tsx
RUN sed -i "1s|^|import { NavFix } from './NavFix';\n|" app/layout.tsx
RUN sed -i 's|{children}|<NavFix />{children}|' app/layout.tsx

RUN npm install

RUN npm run build

# Runtime stage
FROM node:20-alpine

WORKDIR /app

ENV NODE_ENV=production

COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

COPY --from=builder /app/Bootcamp ./Bootcamp
COPY --from=builder /app/Mastery ./Mastery
COPY --from=builder "/app/Básico-Claude-Code" "./Básico-Claude-Code"

RUN addgroup -g 1001 -S nodejs && adduser -S nextjs -u 1001
USER nextjs

EXPOSE 3000

ENV HOSTNAME="0.0.0.0"
ENV PORT=3000

CMD ["node", "server.js"]
