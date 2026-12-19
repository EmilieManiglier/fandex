import type { AvatarOptions } from '~/types/user';

export { AVATAR_EYES_VARIANTS } from '#shared/avatar';

// Must match User::MAX_AVATAR_SIZE on the API
export const MAX_AVATAR_SIZE = 2 * 1024 * 1024;

export const AVATAR_BACKGROUND_COLORS = [
  { value: '6366f1', label: 'Indigo' },
  { value: 'a99eff', label: 'Lavande' },
  { value: '14b8a6', label: 'Turquoise' },
  { value: '0ea5e9', label: 'Bleu ciel' },
  { value: '22c55e', label: 'Vert' },
  { value: 'f59e0b', label: 'Ambre' },
  { value: 'f43f5e', label: 'Rose' },
  { value: '1e293b', label: 'Ardoise' }
];

// Avatars offered as they are, before any customisation
export const AVATAR_PRESETS: AvatarOptions[] = [
  { eyes_variant: 'variant01', background_color: '6366f1' },
  { eyes_variant: 'variant02', background_color: '14b8a6' },
  { eyes_variant: 'variant03', background_color: 'f59e0b' },
  { eyes_variant: 'variant04', background_color: 'f43f5e' },
  { eyes_variant: 'variant05', background_color: '0ea5e9' },
  { eyes_variant: 'variant06', background_color: 'a99eff' },
  { eyes_variant: 'variant07', background_color: '22c55e' },
  { eyes_variant: 'variant08', background_color: '1e293b' },
  { eyes_variant: 'variant03', background_color: '6366f1' },
  { eyes_variant: 'variant06', background_color: 'f59e0b' },
  { eyes_variant: 'variant08', background_color: '14b8a6' },
  { eyes_variant: 'variant01', background_color: 'f43f5e' }
];
