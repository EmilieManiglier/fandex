import type { List } from '~/types/list';

const FAVORITES_SLUG = 'favorites';

export const useFavorites = () => {
  const authStore = useAuthStore();
  // Use useState to share state across component instances
  const favoritesList = useState<List | null>('favoritesList', () => null);
  const isLoading = useState<boolean>('favoritesLoading', () => false);

  const isAuthenticated = computed(() => !!authStore.currentUser);

  async function fetchFavorites() {
    if (!isAuthenticated.value) return;

    isLoading.value = true;
    try {
      const { data } = await useApiFetch<List>(`/lists/${FAVORITES_SLUG}`);
      if (data.value) {
        favoritesList.value = data.value;
      }
    } finally {
      isLoading.value = false;
    }
  }

  function isInFavorites(workSlug: string): boolean {
    if (!favoritesList.value?.works) return false;
    return favoritesList.value.works.some((work) => work.slug === workSlug);
  }

  async function addToFavorites(workSlug: string): Promise<boolean> {
    if (!isAuthenticated.value) return false;

    try {
      const { data, error } = await useApiFetch<List>(`/lists/${FAVORITES_SLUG}/works`, {
        method: 'POST',
        body: { work_slug: workSlug }
      });

      if (error.value || !data.value) return false;

      favoritesList.value = data.value;
      return true;
    } catch {
      return false;
    }
  }

  async function removeFromFavorites(workSlug: string): Promise<boolean> {
    if (!isAuthenticated.value) return false;

    try {
      const { error } = await useApiFetch(`/lists/${FAVORITES_SLUG}/works/${workSlug}`, {
        method: 'DELETE'
      });

      if (error.value) return false;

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
