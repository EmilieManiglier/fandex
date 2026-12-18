import type { ContentLanguage } from '~/types/user';

// Must match Work::CONTENT_LANGUAGES on the API
export const CONTENT_LANGUAGES: { value: ContentLanguage; label: string }[] = [
  { value: 'en', label: 'Anglais' },
  { value: 'fr', label: 'Français' },
  { value: 'ko', label: 'Coréen' },
  { value: 'ja', label: 'Japonais' },
  { value: 'other', label: 'Autres langues' }
];
