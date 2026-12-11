FROM node:24-slim

RUN apt-get update -y \
  && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY prisma7.config.ts tsconfig.json ./
COPY prisma ./prisma
RUN npx prisma generate

COPY src ./src

EXPOSE 3000

# compose.yaml monta ./backend sobre /app para desarrollo en caliente. Ese montaje oculta el cliente
# generado arriba (src/generated/prisma está en .gitignore), así que se vuelve a generar al iniciar.
CMD ["sh", "-c", "npx prisma generate && npm run dev"]
