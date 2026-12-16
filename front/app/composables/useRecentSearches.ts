const STORAGE_KEY = 'fandex-recent-searches';
const MAX_RECENT_SEARCHES = 5;

function readStoredSearches(): string[] {
  try {
    const stored = JSON.parse(localStorage.getItem(STORAGE_KEY) ?? '[]');
    return Array.isArray(stored) ? stored.filter((term) => typeof term === 'string') : [];
  } catch {
    return [];
  }
}

function storeSearches(searches: string[]) {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(searches));
  } catch {
    // Storage may be unavailable (private browsing): recent searches only live in memory
  }
}

// Recent search terms are a per-device convenience, kept in localStorage
export const useRecentSearches = () => {
  const recentSearches = useState<string[]>('recentSearches', () => []);

  function loadRecentSearches() {
    recentSearches.value = readStoredSearches();
  }

  function addRecentSearch(term: string) {
    const trimmedTerm = term.trim();
    if (!trimmedTerm) return;

    recentSearches.value = [
      trimmedTerm,
      ...recentSearches.value.filter((search) => search.toLowerCase() !== trimmedTerm.toLowerCase())
    ].slice(0, MAX_RECENT_SEARCHES);
    storeSearches(recentSearches.value);
  }

  function removeRecentSearch(term: string) {
    recentSearches.value = recentSearches.value.filter((search) => search !== term);
    storeSearches(recentSearches.value);
  }

  function clearRecentSearches() {
    recentSearches.value = [];
    storeSearches([]);
  }

  return {
    recentSearches,
    loadRecentSearches,
    addRecentSearch,
    removeRecentSearch,
    clearRecentSearches
  };
};
