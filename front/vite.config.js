import { defineConfig } from 'vite';
import vue from '@vitejs/plugin-vue';
import tailwindcss from '@tailwindcss/vite';
import path from 'path';

// https://vitejs.dev/config/
export default defineConfig({
  build: {
    sourcemap: true
  },
  server: {
    port: 5200,
    watch: {
      usePolling: true
    },
    proxy: {
      '^/(api|admin|letter_opener|sidekiq|coverage|rails|healthcheck)': {
        target: 'http://localhost:3000',
        changeOrigin: false,
        secure: false,
        ws: false
      }
    }
  },
  plugins: [vue(), tailwindcss()],
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src')
    },
    extensions: ['*', '.js', '.scss']
  }
});
