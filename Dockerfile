FROM node:20-alpine AS builder

WORKDIR /app

RUN apk add --no-cache git

RUN git clone --depth 1 https://github.com/DaianaDiMorais-01/CursoAIOX.git .

# Patch next.config.js to use standalone output
RUN sed -i 's/const nextConfig = {/const nextConfig = {\n  output: "standalone",/' next.config.js

# Fix: Create a client component that forces traditional navigation
# The Next.js App Router client-side router doesn't initialize properly in Docker
RUN cat > app/NavFix.tsx << 'NAVFIX'
'use client';
import { useEffect } from 'react';
export function NavFix() {
  useEffect(() => {
    const handler = (e: MouseEvent) => {
      const anchor = (e.target as HTMLElement).closest('a[href]') as HTMLAnchorElement | null;
      if (anchor && anchor.href && anchor.href.startsWith(window.location.origin)) {
        e.preventDefault();
        e.stopPropagation();
        window.location.href = anchor.href;
      }
    };
    document.addEventListener('click', handler, true);
    return () => document.removeEventListener('click', handler, true);
  }, []);
  return null;
}
NAVFIX

# Inject NavFix into layout.tsx
RUN sed -i "1s|^|import { NavFix } from './NavFix';\n|" app/layout.tsx
RUN sed -i 's|<body|<body><NavFix /><div style={{display:"contents"}}|' app/layout.tsx
RUN sed -i 's|</body>|</div></body>|' app/layout.tsx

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
