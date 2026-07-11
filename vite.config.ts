import { defineConfig } from 'vite'

// Optionally allow the dev server to be reached via an extra hostname (e.g. a
// remote dev box) without hardcoding it: VITE_ALLOWED_HOST=host pnpm dev
const allowedHosts = process.env.VITE_ALLOWED_HOST
  ? [process.env.VITE_ALLOWED_HOST]
  : []

export default defineConfig({
  server: {
    host: '127.0.0.1',
    port: 4015,
    strictPort: true,
    allowedHosts,
  },
})
