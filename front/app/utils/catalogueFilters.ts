import type { LocationQuery, LocationQueryValue } from 'vue-router';
import type { CatalogueFilter, FilterValue, YearRange } from '~/types/catalogue';

type QueryValue = LocationQueryValue | LocationQueryValue[] | undefined;
// Params of a filter, `undefined` removes them from the URL
export type FilterParams = Record<string, string | string[] | undefined>;

function toArray(value: QueryValue): string[] {
  const values = Array.isArray(value) ? value : [value];
  return values.filter((item): item is string => !!item);
}

function firstValue(value: QueryValue): string | null {
  return toArray(value)[0] ?? null;
}

function toYear(value: QueryValue): number | null {
  const year = Number(firstValue(value));
  return Number.isInteger(year) && year > 0 ? year : null;
}

export function emptyFilterValue(filter: CatalogueFilter): FilterValue {
  switch (filter.selection) {
    case 'multiple':
      return [];
    case 'range':
      return { from: null, to: null };
    case 'toggle':
      return false;
    default:
      return null;
  }
}

export function isFilterActive(filter: CatalogueFilter, value: FilterValue): boolean {
  switch (filter.selection) {
    case 'multiple':
      return (value as string[]).length > 0;
    case 'range':
      return (value as YearRange).from !== null || (value as YearRange).to !== null;
    default:
      return !!value;
  }
}

export function readFilterValue(filter: CatalogueFilter, query: LocationQuery): FilterValue {
  const [param, secondParam] = filter.params as [string, string?];

  switch (filter.selection) {
    case 'multiple':
      return toArray(query[param]);
    case 'range':
      return { from: toYear(query[param]), to: secondParam ? toYear(query[secondParam]) : null };
    case 'toggle':
      return firstValue(query[param]) === 'true';
    default:
      return firstValue(query[param]);
  }
}

export function filterParams(filter: CatalogueFilter, value: FilterValue): FilterParams {
  const [param, secondParam] = filter.params as [string, string?];

  switch (filter.selection) {
    case 'multiple': {
      const values = value as string[];
      return { [param]: values.length ? values : undefined };
    }
    case 'range': {
      const { from, to } = value as YearRange;
      return {
        [param]: from !== null ? String(from) : undefined,
        ...(secondParam ? { [secondParam]: to !== null ? String(to) : undefined } : {})
      };
    }
    case 'toggle':
      return { [param]: value ? 'true' : undefined };
    default:
      return { [param]: (value as string | null) ?? undefined };
  }
}

// Short description of the selected values, displayed on the pills (e.g. "Action, Drame" or "2020 – 2024")
export function summarizeFilterValue(
  filter: CatalogueFilter,
  value: FilterValue,
  optionLabel: (value: string) => string
): string | null {
  if (!isFilterActive(filter, value)) return null;

  switch (filter.selection) {
    case 'multiple': {
      const [firstLabel, ...others] = (value as string[]).map(optionLabel);
      return others.length ? `${firstLabel} +${others.length}` : (firstLabel ?? null);
    }
    case 'range':
      return formatYearRange(value as YearRange);
    case 'toggle':
      return 'Oui';
    default:
      return optionLabel(value as string);
  }
}

export function formatYearRange({ from, to }: YearRange): string {
  if (from !== null && to !== null) return from === to ? `${from}` : `${from} – ${to}`;
  if (from !== null) return `Depuis ${from}`;
  return `Jusqu'à ${to}`;
}
