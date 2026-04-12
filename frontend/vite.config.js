import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  base: '/10011/',
  server: {
    port: 10022,
    proxy: {
      '/api': {
        target: 'http://localhost:10011',
        changeOrigin: true
      }
    }
  }
})
