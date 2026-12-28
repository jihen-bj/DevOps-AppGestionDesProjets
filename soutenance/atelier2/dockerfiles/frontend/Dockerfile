# Atelier 2 : serveur de développement Angular, comme dans l'énoncé.
# Node 22 au lieu de Node 20 : Angular 22 refuse les versions antérieures à 22.22.3.
FROM node:22-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
EXPOSE 4200
CMD ["npx", "ng", "serve", "--host", "0.0.0.0", "--port", "4200"]
