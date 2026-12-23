import { defineConfig } from 'astro/config';
import sitemap from '@astrojs/sitemap';

// https://astro.build/config
export default defineConfig({
  site: 'https://yogis-site.pages.dev', // update when custom domain is live
  integrations: [
    sitemap({
      // Private/utility pages stay out of search results.
      filter: (page) => !/\/(account|reset-password|404|admin)\/?$/.test(new URL(page).pathname),
    }),
  ],
});
