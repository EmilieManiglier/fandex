import type { WorkType } from '~/types/work';

// A work missing from the search results: admins can create it, other users ask for its addition
export function useMissingWorkLink() {
  const { currentUser } = storeToRefs(useAuthStore());
  const isAdmin = computed(() => currentUser.value?.admin === true);

  const missingWorkLink = (title = '', workType: WorkType | null = null) =>
    isAdmin.value ? newWorkLink(title, workType) : mediaRequestLink(title);

  return { isAdmin, missingWorkLink };
}
