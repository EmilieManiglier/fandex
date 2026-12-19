import type { Work } from '~/types/work';

// What the modal needs to show a work: a full work, a franchise work or a season all fit
export type ListableWork = Pick<Work, 'slug' | 'title' | 'poster' | 'work_type'> & {
  // Set on a season: default lists then only hold its main work
  parent_work_id?: number | null;
  // Set on a season page, so that the user can choose between the season and its whole main work
  parent_work?: ListableWork | null;
};

export const useAddToListModal = () => {
  const work = useState<ListableWork | null>('addToListWork', () => null);
  const open = useState<boolean>('addToListOpen', () => false);
  // Changes after each save, so that pages depending on the lists content can reload
  const savedAt = useState<number>('addToListSavedAt', () => 0);

  function openAddToList(target: ListableWork) {
    work.value = target;
    open.value = true;
  }

  function notifySaved() {
    savedAt.value = Date.now();
  }

  return { work, open, savedAt, openAddToList, notifySaved };
};
