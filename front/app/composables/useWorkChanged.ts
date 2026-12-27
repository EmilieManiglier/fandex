import type { ListableWork } from './useAddToListModal';

// Tells the work page that a component changed the work (e.g. it went to "Vu"), so that the page reloads it
export const useWorkChanged = () => {
  const lastChange = useState<{ work: ListableWork; at: number } | null>('workChanged', () => null);

  function notifyWorkChanged(work: ListableWork) {
    lastChange.value = { work, at: Date.now() };
  }

  return { lastChange, notifyWorkChanged };
};
