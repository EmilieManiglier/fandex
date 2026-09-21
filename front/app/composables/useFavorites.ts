import type { List } from '~/types/list';

const FAVORITES_SLUG = 'favorites';

export const useFavorites = () => {
  const authStore = useAuthStore();
  // Use useState to share state across component instances
  const favoritesList = useState<List | null>('favoritesList', () => null);
  const isLoading = useState<boolean>('favoritesLoading', () => false);
  const favoriteSlugs = computed(
    () => new Set(favoritesList.value?.works?.map((work) => work.slug) ?? [])
  );

  const isAuthenticated = computed(() => !!authStore.currentUser);
  const apiFetch = useApiFetchRaw();

  async function fetchFavorites() {
    if (!isAuthenticated.value) return;

    isLoading.value = true;
    try {
      const data = await apiFetch<List>(`/lists/${FAVORITES_SLUG}`);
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
        body: { work_slug: workSlug }
      });

      if (!data) return false;

      favoritesList.value = data;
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

      // Update local state
      if (favoritesList.value?.works) {
        favoritesList.value.works = favoritesList.value.works.filter(
          (work) => work.slug !== workSlug
        );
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
