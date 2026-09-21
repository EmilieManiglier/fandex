import type { List } from '~/types/list';

export function useWorkList() {
  const toast = useToast();
  const apiFetch = useApiFetchRaw();

  async function addWorkToList(list: List, workSlug: string) {
    try {
      await apiFetch(`/lists/${list.slug}/works`, {
        method: 'POST',
        body: { work_slug: workSlug }
      });

      toast.add({
        title: `L'œuvre a été ajoutée à la liste "${list.name}"`,
        color: 'success'
      });
    } catch {
      toast.add({
        title: `Impossible d'ajouter l'œuvre à la liste "${list.name}". Veuillez réessayer.`,
        color: 'error'
      });
    }
  }

  async function removeWorkFromList(list: List, workSlug: string): Promise<boolean> {
    try {
      await apiFetch(`/lists/${list.slug}/works/${workSlug}`, {
        method: 'DELETE'
      });

      toast.add({
        title: `L'œuvre a été retirée de la liste "${list.name}"`,
        color: 'success'
      });
      return true;
    } catch {
      toast.add({
        title: `Impossible de retirer l'œuvre de la liste "${list.name}". Veuillez réessayer.`,
        color: 'error'
      });
      return false;
    }
  }

  return {
    addWorkToList,
    removeWorkFromList
  };
}
