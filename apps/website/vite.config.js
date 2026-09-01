import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

const localSupportChatProxy = {
  target: 'https://get-estimates-whatchimp-bot.laiba-getestimates-pk.workers.dev',
  changeOrigin: true,
  rewrite: () => '/api/chat',
  configure(proxy) {
    proxy.on('proxyReq', (proxyRequest) => {
      proxyRequest.removeHeader('origin')
    })
  },
}

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  server: {
    proxy: {
      '/api/local-support-chat': localSupportChatProxy,
    },
  },
  preview: {
    proxy: {
      '/api/local-support-chat': localSupportChatProxy,
    },
  },
})
