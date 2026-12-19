<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames';
import type { AvatarOptions, HiddenContent } from '~/types/user';

useSeoMeta({
  title: 'Fandex - Personnalisez votre espace',
  ogTitle: 'Fandex - Personnalisez votre espace',
  description:
    'Choisissez votre avatar, les types d’œuvres et les langues que vous souhaitez voir sur Fandex.',
  ogDescription:
    'Choisissez votre avatar, les types d’œuvres et les langues que vous souhaitez voir sur Fandex.'
});

definePageMeta({
  path: ROUTES.registerContent,
  layout: 'auth',
  hidePosters: true,
  // The user is signed in once their email is confirmed: only they can choose their content
  middleware: () => {
    if (!useAuthStore().currentUser) return navigateTo(ROUTES.login);
  }
});

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const avatarOptions = ref<AvatarOptions | null>(currentUser.value?.avatar_options ?? null);
// Uploaded image, replacing the DiceBear avatar
const {
  input: avatarInput,
  file: avatarFile,
  preview: avatarPreview,
  open: openAvatarInput,
  select: selectAvatarImage,
  clear: clearAvatarImage
} = useAvatarUpload();

// Without a new choice, the image already saved (e.g. when coming back to this step) stays shown
const avatarPreviewSrc = computed(() => {
  if (avatarPreview.value) return avatarPreview.value;
  if (avatarOptions.value) return undefined;

  return currentUser.value?.avatar || undefined;
});

function handleAvatarChange(event: Event) {
  if (selectAvatarImage(event)) avatarOptions.value = null;
}

// Choosing a DiceBear avatar drops the uploaded image
watch(avatarOptions, (options) => {
  if (options) clearAvatarImage();
});

const hiddenContent = ref<HiddenContent>({ ...currentUser.value?.hidden_content });
const isSubmitting = ref(false);

// Saves the avatar only when a new one is chosen
async function saveAvatar() {
  if (avatarFile.value) {
    const saved = await authStore.updateAvatar(avatarFile.value);
    // Not sent again if the content preferences fail and the form is submitted once more
    if (saved) clearAvatarImage();
    return saved;
  }

  if (!avatarOptions.value) return true;
  if (sameAvatarOptions(avatarOptions.value, currentUser.value?.avatar_options ?? null)) {
    return true;
  }

  return authStore.updateAvatar(avatarOptions.value);
}

async function handleSubmit() {
  isSubmitting.value = true;
  const avatarSaved = await saveAvatar();
  const error = avatarSaved ? await authStore.updateHiddenContent(hiddenContent.value) : null;
  isSubmitting.value = false;

  if (!avatarSaved) {
    toast.error('Impossible d’enregistrer votre avatar');
    return;
  }

  if (error) {
    toast.error(error);
    return;
  }

  await navigateTo(ROUTES.catalogue);
}
</script>

<template>
  <div>
    <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
      Étape 3 sur 3
    </span>
    <h1 class="heading-1 mb-3 font-bold text-pretty">Personnalisez votre espace</h1>
    <h2 class="mb-8 text-gray-300">
      Choisissez votre avatar et les contenus qui vous intéressent. Vous pourrez changer d'avis à
      tout moment depuis votre profil.
    </h2>

    <form class="flex w-full flex-col gap-8" @submit.prevent="handleSubmit">
      <section class="flex flex-col gap-4">
        <h3 class="text-lg font-bold">Votre avatar</h3>
        <FormAvatarPicker
          v-model="avatarOptions"
          :seed="currentUser?.username ?? ''"
          :preview-src="avatarPreviewSrc"
        >
          <template #actions>
            <UButton type="button" icon="lucide:upload" @click="openAvatarInput">
              Télécharger une image
            </UButton>
          </template>
        </FormAvatarPicker>
        <input
          ref="avatarInput"
          type="file"
          accept="image/jpg, image/jpeg, image/png, image/webp"
          class="hidden"
          @change="handleAvatarChange"
        />
        <p class="text-xs text-gray-300">
          Choisissez un avatar à votre initiale ou téléchargez une image (JPG, PNG ou WEBP, 2Mo
          maximum).
        </p>
      </section>

      <section class="flex flex-col gap-4">
        <h3 class="text-lg font-bold">Vos contenus</h3>
        <p class="text-sm text-gray-300">
          Désactivez les types d'œuvres ou les langues qui ne vous intéressent pas.
        </p>
        <FormContentPreferences v-model="hiddenContent" />
      </section>

      <div class="mb-12 flex flex-col-reverse gap-3 sm:flex-row">
        <UButton
          :to="ROUTES.catalogue"
          color="neutral"
          variant="outline"
          class="justify-center sm:w-auto"
          :disabled="isSubmitting"
        >
          Passer
        </UButton>
        <UButton
          type="submit"
          class="grow justify-center"
          trailing-icon="lucide:arrow-right"
          :loading="isSubmitting"
        >
          Découvrir le catalogue
        </UButton>
      </div>
    </form>
  </div>
</template>
