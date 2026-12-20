import type { Term } from '~/types/term';

// Terms of use in effect, null while none is: the API then answers an empty object.
// Shared key, so that the page, the sign up form and the acceptance modal fetch them once
export const useTerms = () =>
  useApiFetch<Term | null>('/terms', {
    key: 'terms',
    transform: (term) => (term && 'id' in term ? term : null)
  });

export const formatTermsDate = (date: string) =>
  new Date(date).toLocaleDateString('fr-FR', { day: 'numeric', month: 'long', year: 'numeric' });
