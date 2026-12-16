import type { List } from '~/types/list';

// Number of lists of the current user, displayed as a counter in the mobile tab bar
export const useListsCount = () => {
  const listsCount = useState<number | null>('listsCount', () => null);
  const apiFetch = useApiFetchRaw();

  async function fetchListsCount() {
    try {
      const data = await apiFetch<{ lists: List[] }>('/lists');
      listsCount.value = data.lists.length;
    } catch {
      listsCount.value = null;
    }
  }

  function setListsCount(count: number | null) {
    listsCount.value = count;
  }

  return { listsCount, fetchListsCount, setListsCount };
};
