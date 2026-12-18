const compactUnits = [
  { value: 1_000_000, suffix: 'M' },
  { value: 1_000, suffix: 'k' }
] as const;

// Exact count with French thousands separators, e.g. 12345 -> "12 345"
export const formatExactCount = (count: number): string => count.toLocaleString('fr-FR');

// Short count for badges, rounded down: 8432 -> "8k+", 8000 -> "8k", 1250000 -> "1M+", 950 -> "950"
export function formatCompactCount(count: number): string {
  const unit = compactUnits.find((candidate) => count >= candidate.value);
  if (!unit) return String(count);

  const rounded = Math.floor(count / unit.value);
  return `${rounded}${unit.suffix}${count % unit.value === 0 ? '' : '+'}`;
}
