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
