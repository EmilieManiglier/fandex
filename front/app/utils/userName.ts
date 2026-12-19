import type { PublicUser } from '~/types/user';

// Firstname and lastname when known (always for the current user, only if published for the others),
// the username otherwise
export const displayName = (user: PublicUser): string => {
  const fullname = [user.firstname, user.lastname]
    .map((name) => name?.trim())
    .filter(Boolean)
    .join(' ');

  return fullname || user.username || '';
};

// Up to two initials, one per word, from the first letter or digit of each word: unlike the default
// UAvatar fallback, which takes the first UTF-16 unit and breaks emoji into an unknown character
export const nameInitials = (name: string): string =>
  name
    .split(/\s+/)
    .map((word) => word.match(/[\p{L}\p{N}]/u)?.[0])
    .filter(Boolean)
    .slice(0, 2)
    .join('');
