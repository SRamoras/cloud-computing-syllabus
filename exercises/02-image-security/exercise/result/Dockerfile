FROM node:27.0.0-alpha.0.2.0-alpine3.23 AS build

WORKDIR /app

COPY package.json .
COPY package-lock.json .

RUN npm ci

COPY . .

RUN npm run build




FROM node:24-alpine AS server

WORKDIR /app

ENV PORT=8080

COPY --from=build --chown=node:node /app/.next/standalone ./
COPY --from=build --chown=node:node /app/.next/static ./.next/static
COPY --from=build --chown=node:node /app/public ./public
USER 1000:1000
EXPOSE 8080

CMD ["node", "server.js"] 