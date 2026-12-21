import type { AppNotification } from '~/types/notification';

// A season is named after its main work, e.g. "The Bear - Saison 3"
export function notificationWorkTitle({ work }: AppNotification): string {
  if (!work.parent_title) return work.title;

  return `${work.parent_title} - Saison ${work.season_number}`;
}

// "Sortie aujourd'hui", "Sortie hier" or "Sortie le 18 décembre": the noun suits every work type"
export function releaseDateLabel(releasedOn: string, today = new Date()): string {
  const [year, month, day] = releasedOn.split('-').map(Number) as [number, number, number];
  const releaseDate = new Date(year, month - 1, day);
  const startOfToday = new Date(today.getFullYear(), today.getMonth(), today.getDate());
  const daysAgo = Math.round((startOfToday.getTime() - releaseDate.getTime()) / 86_400_000);

  if (daysAgo === 0) return 'Sortie aujourd’hui';
  if (daysAgo === 1) return 'Sortie hier';

  return `Sortie le ${releaseDate.toLocaleDateString('fr-FR', { day: 'numeric', month: 'long' })}`;
}
