import { string } from 'yup';

const characterCount = (value: string) => [...value].length;

export const usernameSchema = string()
  .required('Ce champ est requis')
  .test('min-length', "Le nom d'utilisateur doit comporter au moins 3 caractères", (value) =>
    value ? characterCount(value) >= 3 : true
  )
  .test('max-length', "Le nom d'utilisateur ne peut pas dépasser 30 caractères", (value) =>
    value ? characterCount(value) <= 30 : true
  )
  .test('not-only-spaces', "Nom d'utilisateur invalide", (value) =>
    value ? value.trim().length > 0 : true
  )
  .test('no-leading-trailing-spaces', 'Ne doit pas commencer ou finir par un espace', (value) =>
    value ? value === value.trim() : true
  )
  // Rejects usernames made of emoji or symbols only
  .test('letter-or-digit', 'Doit contenir au moins une lettre ou un chiffre', (value) =>
    value ? /[\p{L}\p{N}]/u.test(value) : true
  );

// Icon at the end of the username input: a check once the username is valid and available, a cross otherwise
export const usernameFieldIcon = (
  username: string,
  { checking, taken }: { checking: boolean; taken: boolean }
): { icon: string; class: string } | undefined => {
  if (checking || !username) return undefined;

  return !taken && usernameSchema.isValidSync(username)
    ? { icon: 'material-symbols:check-rounded', class: 'text-success' }
    : { icon: 'material-symbols:close-rounded', class: 'text-error' };
};
