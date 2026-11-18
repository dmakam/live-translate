# Live Translate - designed and built by Satyasai Dhiraj Makam (https://www.linkedin.com/in/dhirajmakam/). MIT License, see LICENSE.
FROM node:22-alpine
WORKDIR /app
# ffmpeg turns the OpenAI engine's audio into small MP3 clips
RUN apk add --no-cache ffmpeg
COPY package.json package-lock.json ./
RUN npm ci --omit=dev
COPY server.js ./
COPY public ./public
RUN mkdir -p /app/data && chown node:node /app/data
USER node
ENV PORT=3000
EXPOSE 3000
CMD ["node", "server.js"]
