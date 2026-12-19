import { toast } from '@yusufceng1z/ding-vue';
import { MAX_AVATAR_SIZE } from '~/constants/avatar';

// Image picked for the avatar, with its local preview, until it is saved
export function useAvatarUpload() {
  const input = ref<HTMLInputElement | null>(null);
  const file = ref<File | null>(null);
  const preview = ref<string | null>(null);

  function clear() {
    if (preview.value) URL.revokeObjectURL(preview.value);
    file.value = null;
    preview.value = null;
    if (input.value) input.value.value = '';
  }

  // Returns whether an image was picked: a too large one is refused
  function select(event: Event): boolean {
    const picked = (event.target as HTMLInputElement).files?.[0];
    if (!picked) return false;

    if (picked.size > MAX_AVATAR_SIZE) {
      toast.error('Image trop volumineuse (2Mo maximum)');
      return false;
    }

    clear();
    file.value = picked;
    preview.value = URL.createObjectURL(picked);
    return true;
  }

  onBeforeUnmount(clear);

  return { input, file, preview, open: () => input.value?.click(), select, clear };
}
