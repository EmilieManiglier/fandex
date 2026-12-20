<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';

// Asks the signed in user to accept the terms in effect, when a new version was published since their last
// acceptance: it cannot be closed without accepting them or signing out
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { data: term, refresh } = useTerms();

const accepting = ref(false);

const open = computed(
  () => !!currentUser.value && !!term.value && !term.value.has_accepted_last_version
);

// The acceptance belongs to the signed in user
watch(
  () => currentUser.value?.username,
  () => refresh()
);

async function accept() {
  accepting.value = true;

  try {
    await useApiFetchRaw()('/user_terms', { method: 'POST' });
  } catch {
    toast.error('L’acceptation des CGU a échoué. Veuillez réessayer.');
  } finally {
    // Also when already accepted from another tab: the API then refuses a second acceptance
    await refresh();
    accepting.value = false;
  }
}
</script>

<template>
  <UModal v-if="term" :open="open" :dismissible="false" :close="false">
    <template #content>
      <div class="p-6">
        <p class="heading-5 mb-4 font-bold">Nos conditions d’utilisation évoluent</p>

        <p class="text-sm">
          La version {{ term.version }} des conditions générales d’utilisation est en vigueur depuis
          le {{ formatTermsDate(term.effective_at) }}. Merci de la lire et de l’accepter pour
          continuer à utiliser votre compte.
        </p>

        <UButton
          :to="term.document_url"
          target="_blank"
          external
          variant="link"
          icon="lucide:file-text"
          class="mt-4 px-0"
        >
          Consulter les CGU (PDF)
        </UButton>

        <div class="mt-6 flex flex-wrap items-center gap-4">
          <UButton variant="outline" color="neutral" class="h-fit py-2!" @click="authStore.logout">
            Se déconnecter
          </UButton>

          <UButton class="h-fit py-2!" :loading="accepting" @click="accept">
            J’accepte les CGU
          </UButton>
        </div>
      </div>
    </template>
  </UModal>
</template>
