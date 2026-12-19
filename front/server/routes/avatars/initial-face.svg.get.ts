import { Avatar, Style } from '@dicebear/core';
import definition from '@dicebear/styles/initial-face.json';
import {
  AVATAR_BACKGROUND_COLOR_FORMAT,
  AVATAR_EYES_VARIANTS,
  AVATAR_SEED_MAX_LENGTH
} from '#shared/avatar';

// Untyped definition: the options are checked below against the shared lists, then by DiceBear itself
const style: Style = new Style(definition);

// Same query, same SVG: browsers and the CDN keep it for a year
const HEADERS = {
  'Content-Type': 'image/svg+xml; charset=utf-8',
  'Cache-Control': 'public, max-age=31536000, immutable',
  'X-Content-Type-Options': 'nosniff',
  // Opened on its own, the SVG can neither run scripts nor load anything
  'Content-Security-Policy': "default-src 'none'; style-src 'unsafe-inline'"
};

const isString = (value: unknown): value is string => typeof value === 'string';

// Draws the DiceBear avatar here rather than through api.dicebear.com, so that no visitor data reaches a third party
export default defineEventHandler((event) => {
  const { seed, eyesVariant, backgroundColor } = getQuery(event);

  const valid =
    isString(seed) &&
    [...seed].length <= AVATAR_SEED_MAX_LENGTH &&
    isString(eyesVariant) &&
    AVATAR_EYES_VARIANTS.includes(eyesVariant) &&
    isString(backgroundColor) &&
    AVATAR_BACKGROUND_COLOR_FORMAT.test(backgroundColor);

  if (!valid) throw createError({ statusCode: 400, statusMessage: 'Invalid avatar options' });

  setResponseHeaders(event, HEADERS);

  return new Avatar(style, { seed, eyesVariant, backgroundColor }).toString();
});
