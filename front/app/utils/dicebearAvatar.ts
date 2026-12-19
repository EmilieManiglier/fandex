import { AVATAR_BACKGROUND_COLORS, AVATAR_EYES_VARIANTS } from '~/constants/avatar';
import { AVATAR_PATH } from '#shared/avatar';
import type { AvatarOptions } from '~/types/user';

// Same URL as the one built by the API (User#dicebear_avatar_url), so that the preview matches the saved avatar
export const dicebearAvatarUrl = (seed: string, options: AvatarOptions): string => {
  const params = new URLSearchParams({
    backgroundColor: options.background_color,
    eyesVariant: options.eyes_variant,
    seed
  });

  return `${AVATAR_PATH}?${params}`;
};

export const sameAvatarOptions = (a: AvatarOptions | null, b: AvatarOptions | null): boolean =>
  !!a && !!b && a.eyes_variant === b.eyes_variant && a.background_color === b.background_color;

const randomItem = <T>(items: T[]): T => items[Math.floor(Math.random() * items.length)]!;

export const randomAvatarOptions = (): AvatarOptions => ({
  eyes_variant: randomItem(AVATAR_EYES_VARIANTS),
  background_color: randomItem(AVATAR_BACKGROUND_COLORS).value
});
