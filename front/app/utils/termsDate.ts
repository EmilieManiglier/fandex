// The API stores the effective date at midnight in Paris: formatted in this time zone, so that the server
// (UTC on Vercel) and the browser render the same day
export const formatTermsDate = (date: string) =>
  new Date(date).toLocaleDateString('fr-FR', {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
    timeZone: 'Europe/Paris'
  });
