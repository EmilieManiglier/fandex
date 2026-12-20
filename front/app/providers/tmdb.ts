import { defineProvider } from '@nuxt/image/runtime';

// Widths TMDB serves every image in, from its own CDN: resizing them costs nothing, unlike an image optimization
// service (the Vercel one is billed per transformation)
const TMDB_WIDTHS = [92, 154, 185, 342, 500, 780, 1280] as const;
const TMDB_IMAGE_PATTERN = /^(https:\/\/image\.tmdb\.org\/t\/p\/)[^/]+(\/.+)$/;

// Smallest TMDB width covering the requested one, the original image beyond the largest
function tmdbSize(width: number) {
  const size = TMDB_WIDTHS.find((tmdbWidth) => tmdbWidth >= width);
  return size ? `w${size}` : 'original';
}

// TMDB images are requested at the size closest to the displayed one, other images (uploaded ones) as they are
export default defineProvider({
  getImage: (src, { modifiers }) => {
    const match = src.match(TMDB_IMAGE_PATTERN);
    const width = Number(modifiers?.width || 0);
    if (!match || !width) return { url: src };

    const [, base, path] = match;
    return { url: `${base}${tmdbSize(width)}${path}` };
  }
});
