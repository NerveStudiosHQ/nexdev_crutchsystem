import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// FiveM serves the NUI page via `nui://<resource>/html/dist/index.html`.
// The asset URLs inside index.html need to resolve relative to that path, so
// base must be './' — never a leading '/'.
export default defineConfig({
  plugins: [react()],
  base: './',
  build: {
    outDir: 'dist',
    emptyOutDir: true,
    assetsDir: 'assets',
    sourcemap: false,
    rollupOptions: {
      output: {
        // Stable predictable names — easier for FiveM's `files{}` glob.
        entryFileNames: 'assets/[name]-[hash].js',
        chunkFileNames: 'assets/[name]-[hash].js',
        assetFileNames: 'assets/[name]-[hash][extname]',
      },
    },
  },
});
