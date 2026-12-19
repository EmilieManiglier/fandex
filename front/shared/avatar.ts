// Avatars drawn by the front app server with DiceBear "initial-face": the mouth is the initial of the seed
// (the username). Must match User::AVATAR_PATH and User::AVATAR_EYES_VARIANTS on the API
export const AVATAR_PATH = '/avatars/initial-face.svg';

export const AVATAR_EYES_VARIANTS = Array.from(
  { length: 8 },
  (_, index) => `variant${String(index + 1).padStart(2, '0')}`
);

export const AVATAR_BACKGROUND_COLOR_FORMAT = /^[0-9a-f]{6}$/i;

// Usernames have up to 30 characters: the margin covers a username being edited
export const AVATAR_SEED_MAX_LENGTH = 60;
