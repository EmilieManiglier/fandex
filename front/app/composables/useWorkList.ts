import { toast } from '@yusufceng1z/ding-vue';
import type { List } from '~/types/list';

export function useWorkList() {
  const apiFetch = useApiFetchRaw();

  async function addWorkToList(list: List, workSlug: string) {
    try {
      await apiFetch(`/lists/${list.slug}/works`, {
        method: 'POST',
        body: { work_slug: workSlug }
      });

      toast.success(`L'œuvre a été ajoutée à la liste "${list.name}"`);
    } catch {
      toast.error(`Impossible d'ajouter l'œuvre à la liste "${list.name}". Veuillez réessayer.`);
    }
  }

  async function removeWorkFromList(list: List, workSlug: string): Promise<boolean> {
    try {
      await apiFetch(`/lists/${list.slug}/works/${workSlug}`, {
        method: 'DELETE'
      });

      toast.success(`L'œuvre a été retirée de la liste "${list.name}"`);
      return true;
    } catch {
      toast.error(`Impossible de retirer l'œuvre de la liste "${list.name}". Veuillez réessayer.`);
      return false;
    }
  }

  return {
    addWorkToList,
    removeWorkFromList
  };
}
