import { toast } from '@yusufceng1z/ding-vue';
import type { List } from '~/types/list';

// A move removes the work from its list, a copy keeps it there
export type WorkTransferMode = 'move' | 'copy';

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

  // Adds the work to the target lists in a single request: a move removes it from the list, a copy keeps it
  async function transferWork(
    mode: WorkTransferMode,
    list: List,
    workSlug: string,
    targetLists: List[]
  ): Promise<boolean> {
    const [firstTarget] = targetLists;
    const destination =
      targetLists.length === 1 && firstTarget
        ? `la liste "${firstTarget.name}"`
        : `${targetLists.length} listes`;
    const isMove = mode === 'move';

    try {
      await apiFetch(`/lists/${list.slug}/works/${workSlug}/${mode}`, {
        method: 'POST',
        query: { view: 'with_work_slugs' },
        body: { list_slugs: targetLists.map((target) => target.slug) }
      });

      toast.success(`L'œuvre a été ${isMove ? 'déplacée' : 'copiée'} vers ${destination}`);
      return true;
    } catch {
      toast.error(
        `Impossible de ${isMove ? 'déplacer' : 'copier'} l'œuvre vers ${destination}. Veuillez réessayer.`
      );
      return false;
    }
  }

  return {
    addWorkToList,
    removeWorkFromList,
    transferWork
  };
}
