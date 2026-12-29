<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import type { Work } from '~/types/work';

// Asks to be told by email as soon as an upcoming work is released (see ReleaseAlert in the API)
const props = defineProps<{ work: Work }>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();

const isAlerted = ref(!!props.work.user_release_alert);
const isLoading = ref(false);

// The work is fetched again after a sign in or another change on the page
watch(
  () => props.work.user_release_alert,
  (alerted) => (isAlerted.value = !!alerted)
);

const tooltipContent = { align: 'center', side: 'top', sideOffset: 8 } as const;

function isNotFound(error: unknown) {
  return (error as { statusCode?: number } | undefined)?.statusCode === 404;
}

async function toggleAlert() {
  if (!currentUser.value || isLoading.value) return;

  const enabled = !isAlerted.value;
  isLoading.value = true;

  try {
    await apiFetch(`/works/${props.work.slug}/release_alert`, {
      method: enabled ? 'PUT' : 'DELETE'
    });
    isAlerted.value = enabled;
    if (enabled) trackEvent('release-alert-enabled', { workType: props.work.work_type });
    toast.success(enabled ? 'Alerte de sortie activée' : 'Alerte de sortie désactivée', {
      description: enabled
        ? `Vous recevrez un email dès la sortie de ${props.work.title}.`
        : `Vous ne recevrez plus d’email pour la sortie de ${props.work.title}.`,
      image: props.work.poster ?? undefined
    });
  } catch (error) {
    // Already cancelled elsewhere (e.g. in another tab): the alert is gone anyway
    if (!enabled && isNotFound(error)) isAlerted.value = false;
    else toast.error('Impossible de modifier l’alerte de sortie. Veuillez réessayer.');
  } finally {
    isLoading.value = false;
  }
}
</script>

<template>
  <UTooltip
    text="Connectez-vous pour être alerté de la sortie"
    :delay-duration="0"
    :content="tooltipContent"
    :disabled="!!currentUser"
  >
    <UButton
      :loading="isLoading"
      :icon="isAlerted ? 'lucide:bell-ring' : 'lucide:bell-plus'"
      :color="isAlerted ? 'primary' : 'neutral'"
      :variant="isAlerted ? 'soft' : 'ghost'"
      :aria-pressed="isAlerted"
      size="sm"
      class="p-2"
      @click="toggleAlert"
    >
      Alerte de sortie
    </UButton>
  </UTooltip>
</template>
