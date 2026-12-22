import react from '@vitejs/plugin-react';
import { defineConfig } from 'vitest/config';

// The panel calls the API on its own origin under /v1 (owner decision
// 2026-11-05): in development Vite forwards /v1 to the local server, so the
// __Host- session cookie works without CORS, and Centrifugo's WebSocket to the
// local Centrifugo (compose.yaml allows these origins). The images come from
// imgproxy under /media, uploads go to the storage under /public-media and
// the Excel exports come from it under /private-docs, with the Host
// unchanged, since the server signs them for this origin (ADMIN_PANEL_URL,
// architecture §5.8, §5.9). In production the edge does all five. The ports
// are compose.yaml's; scripts/local-run.mjs sets others.
const { API_PORT = 3000, CENTRIFUGO_PORT = 8000, IMGPROXY_PORT = 8088 } = process.env;
const storage = `http://localhost:${process.env.STORAGE_PORT ?? 3900}`;
const api = {
  '/v1': `http://localhost:${API_PORT}`,
  '/connection/websocket': { target: `ws://localhost:${CENTRIFUGO_PORT}`, ws: true },
  '/media': `http://localhost:${IMGPROXY_PORT}`,
  // Vite's short form would rewrite the Host, which the signature covers.
  '/public-media': { target: storage, changeOrigin: false },
  '/private-docs': { target: storage, changeOrigin: false },
};

export default defineConfig({
  plugins: [react()],
  server: { port: 5173, strictPort: true, proxy: api },
  preview: { port: 4173, strictPort: true, proxy: api },
  // e2e/ holds the Playwright tests.
  test: { include: ['src/**/*.test.ts', 'test/**/*.test.ts'] },
});
