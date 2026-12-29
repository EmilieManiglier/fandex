import { FAVORITES_SLUG, type List } from '~/types/list';

export const useFavorites = () => {
  const authStore = useAuthStore();
  // Use useState to share state across component instances
  const favoritesList = useState<List | null>('favoritesList', () => null);
  const isLoading = useState<boolean>('favoritesLoading', () => false);
  // Only the slugs of the favorites are loaded: the favorite works are fetched where they are displayed
  const favoriteSlugs = computed(() => new Set(favoritesList.value?.work_slugs ?? []));
  const favoritesQuery = { view: 'with_work_slugs' };

  const isAuthenticated = computed(() => !!authStore.currentUser);
  const apiFetch = useApiFetchRaw();

  async function fetchFavorites() {
    if (!isAuthenticated.value) return;

    isLoading.value = true;
    try {
      const data = await apiFetch<List>(`/lists/${FAVORITES_SLUG}`, { query: favoritesQuery });
      if (data) {
        favoritesList.value = data;
      }
    } finally {
      isLoading.value = false;
    }
  }

  function isInFavorites(workSlug: string): boolean {
    return favoriteSlugs.value.has(workSlug);
  }

  async function addToFavorites(workSlug: string): Promise<boolean> {
    if (!isAuthenticated.value) return false;

    try {
      const data = await apiFetch<List>(`/lists/${FAVORITES_SLUG}/works`, {
        method: 'POST',
        query: favoritesQuery,
        body: { work_slug: workSlug }
      });

      if (!data) return false;

      favoritesList.value = data;
      trackEvent('favorite-added');
      return true;
    } catch {
      return false;
    }
  }

  async function removeFromFavorites(workSlug: string): Promise<boolean> {
    if (!isAuthenticated.value) return false;

    try {
      await apiFetch(`/lists/${FAVORITES_SLUG}/works/${workSlug}`, {
        method: 'DELETE'
      });

      if (favoritesList.value) {
        const workSlugs = (favoritesList.value.work_slugs ?? []).filter(
          (slug) => slug !== workSlug
        );
        favoritesList.value = {
          ...favoritesList.value,
          work_slugs: workSlugs,
          works_count: workSlugs.length
        };
      }
      return true;
    } catch {
      return false;
    }
  }

  async function toggleFavorite(workSlug: string): Promise<boolean> {
    if (isInFavorites(workSlug)) {
      return removeFromFavorites(workSlug);
    } else {
      return addToFavorites(workSlug);
    }
  }

  return {
    favoritesList,
    isLoading,
    isAuthenticated,
    fetchFavorites,
    isInFavorites,
    addToFavorites,
    removeFromFavorites,
    toggleFavorite
  };
};
