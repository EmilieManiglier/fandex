import { toast } from '@yusufceng1z/ding-vue';
import type { PaginatedComments, WorkComment } from '~/types/work';

const COMMENTS_PER_PAGE = 10;

// Comments of a work, loaded page by page. The changes of the user are applied to the loaded pages
// rather than reloading them, so that the reader keeps their place in the list.
export const useWorkComments = (workSlug: MaybeRefOrGetter<string>) => {
  const apiFetch = useApiFetchRaw();

  const comments = ref<WorkComment[]>([]);
  const count = ref(0);
  const hasMore = ref(false);
  const loading = ref(false);
  const loadingMore = ref(false);
  // Signing in or out reloads the list: the answer of an older request must not overwrite it
  let latestRequest = 0;

  // before: the last comment already loaded. The next pages are asked from it rather than by number,
  // so that a comment added or deleted in between does not shift them
  async function fetchComments(before?: WorkComment) {
    const request = ++latestRequest;
    const { comments: pageComments, meta } = await apiFetch<PaginatedComments>(
      `/works/${toValue(workSlug)}/comments`,
      { query: { limit: COMMENTS_PER_PAGE, before: before?.id } }
    );
    if (request !== latestRequest) return;

    if (before) {
      comments.value = [...comments.value, ...pageComments];
    } else {
      comments.value = pageComments;
      // From a cursor, the count is the one of the comments left: the total is kept from the first page
      count.value = meta.count;
    }
    hasMore.value = meta.next !== undefined;
  }

  async function load() {
    loading.value = true;
    try {
      await fetchComments();
    } catch {
      toast.error('Impossible de charger les commentaires');
    } finally {
      loading.value = false;
    }
  }

  async function loadMore() {
    if (!hasMore.value || loadingMore.value) return;

    const lastComment = comments.value.at(-1);
    // Every loaded comment was deleted: the list starts over
    if (!lastComment) return load();

    loadingMore.value = true;
    try {
      await fetchComments(lastComment);
    } catch (error) {
      // The last loaded comment was deleted or made private meanwhile: the list starts over
      if ((error as { statusCode?: number }).statusCode === 404) await load();
      else toast.error('Impossible de charger plus de commentaires');
    } finally {
      loadingMore.value = false;
    }
  }

  function add(comment: WorkComment) {
    comments.value = [comment, ...comments.value];
    count.value += 1;
  }

  function update(comment: WorkComment) {
    comments.value = comments.value.map((loaded) => (loaded.id === comment.id ? comment : loaded));
  }

  function remove(comment: WorkComment) {
    comments.value = comments.value.filter(({ id }) => id !== comment.id);
    count.value = Math.max(count.value - 1, 0);
  }

  return {
    comments,
    count,
    hasMore,
    loading,
    loadingMore,
    load,
    loadMore,
    add,
    update,
    remove
  };
};
