const MINUTES_PER_HOUR = 60;
const MINUTES_PER_DAY = 24 * MINUTES_PER_HOUR;

// Duration in days, hours and minutes, the empty parts left out: 1505 -> "1 j 1 h 5 min", 120 -> "2 h", 0 -> "0 min"
export function formatDuration(totalMinutes: number): string {
  const parts = [
    { value: Math.floor(totalMinutes / MINUTES_PER_DAY), suffix: 'j' },
    { value: Math.floor((totalMinutes % MINUTES_PER_DAY) / MINUTES_PER_HOUR), suffix: 'h' },
    { value: totalMinutes % MINUTES_PER_HOUR, suffix: 'min' }
  ].filter((part) => part.value > 0);

  return parts.length ? parts.map((part) => `${part.value} ${part.suffix}`).join(' ') : '0 min';
}

// Duration in hours only, rounded down, for an order of magnitude: 1505 -> "25 h"
export const formatHours = (totalMinutes: number): string =>
  `${Math.floor(totalMinutes / MINUTES_PER_HOUR).toLocaleString('fr-FR')} h`;
