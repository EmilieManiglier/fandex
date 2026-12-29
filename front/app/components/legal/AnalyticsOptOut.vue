<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';

// The choice is kept in the browser: the server cannot know it, so it is read once mounted
const isMeasured = ref(true);
const isReady = ref(false);
// The script sends nothing while the browser asks not to be tracked, whatever the choice made here
const isDoNotTrack = ref(false);

onMounted(() => {
  isDoNotTrack.value = navigator.doNotTrack === '1';
  isMeasured.value = !isDoNotTrack.value && !isAnalyticsOptedOut();
  isReady.value = true;
});

function handleChange(measured: boolean) {
  if (!setAnalyticsOptOut(!measured)) {
    toast.error('Votre navigateur bloque l’enregistrement de ce choix.');
    return;
  }

  isMeasured.value = measured;
  toast.success(
    measured ? 'Mesure d’audience réactivée' : 'Vous ne participez plus à la mesure d’audience'
  );
}
</script>

<template>
  <USwitch
    :model-value="isMeasured"
    :disabled="!isReady || isDoNotTrack"
    label="Participer à la mesure d’audience sur ce navigateur"
    :description="
      isDoNotTrack
        ? 'Désactivée : votre navigateur envoie le signal « Ne pas me suivre ».'
        : undefined
    "
    @update:model-value="handleChange"
  />
</template>
