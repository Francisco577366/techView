# Etapa 1: Instalación de dependencias
FROM node:20-alpine AS deps
# Necesario para que algunas librerías de Node funcionen en Alpine
RUN apk add --no-cache libc6-compat
WORKDIR /app

# Copiamos los archivos que YA NO están vacíos
COPY package.json package-lock.json* ./
# Usamos install en lugar de ci para evitar errores de lockfile en Windows/Linux
RUN npm install

# Etapa 2: Construcción (Build)
FROM node:20-alpine AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Desactivamos telemetría de Next.js
ENV NEXT_TELEMETRY_DISABLED 1

RUN npm run build

# Etapa 3: Ejecución (Runner)
FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV production
ENV NEXT_TELEMETRY_DISABLED 1

RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# Copiamos solo lo esencial para ejecutar la app
COPY --from=builder /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next ./.next
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/package.json ./package.json

USER nextjs

EXPOSE 3000
ENV PORT 3000

CMD ["npm", "start"]