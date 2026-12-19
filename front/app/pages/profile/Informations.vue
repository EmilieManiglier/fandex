<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { boolean, object, string, ref as yupRef } from 'yup';
import type { InferType } from 'yup';
import type { Form, FormSubmitEvent } from '@nuxt/ui';
import { useDebounceFn } from '~/composables/useDebounce';
import type { AvatarOptions, HiddenContent, User } from '~/types/user';

definePageMeta({ path: '/profil/mes-informations', layout: 'profile-layout' });

useSeoMeta({
  title: 'Fandex - Mes informations',
  ogTitle: 'Fandex - Mes informations',
  description: 'Gérez vos informations personnelles sur Fandex.',
  ogDescription: 'Gérez vos informations personnelles sur Fandex.'
});

const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);

const profileSchema = object({
  // Optional: the real name is only shared if the user explicitly chooses to
  lastname: string().trim().default(''),
  firstname: string().trim().default(''),
  showRealName: boolean().default(false),
  email: string().email('Email invalide').required('Ce champ est requis'),
  username: usernameSchema
});

type ProfileFormState = InferType<typeof profileSchema>;

const profile = reactive<ProfileFormState>({
  lastname: '',
  firstname: '',
  email: '',
  username: '',
  showRealName: false
});

const {
  input: avatarInput,
  file: avatarFile,
  preview: avatarPreview,
  open: openAvatarPicker,
  select: selectAvatarImage,
  clear: clearAvatarImage
} = useAvatarUpload();
const avatarRemoved = ref(false);
// DiceBear avatar chosen and not saved yet
const avatarOptions = ref<AvatarOptions | null>(null);
// The DiceBear avatar shows the initial of the username being edited
const avatarSeed = computed(() => profile.username.trim() || currentUser.value?.username || '');

const avatarSrc = computed(() => {
  if (avatarPreview.value) return avatarPreview.value;
  if (avatarOptions.value) return dicebearAvatarUrl(avatarSeed.value, avatarOptions.value);
  if (avatarRemoved.value) return undefined;
  return currentUser.value?.avatar ?? undefined;
});

const isAvatarPickerOpen = ref(false);
const pickedAvatarOptions = ref<AvatarOptions | null>(null);

function openAvatarGenerator() {
  const savedOptions =
    avatarFile.value || avatarRemoved.value ? null : currentUser.value?.avatar_options;
  pickedAvatarOptions.value = avatarOptions.value ?? savedOptions ?? null;
  isAvatarPickerOpen.value = true;
}

function applyAvatarOptions() {
  avatarOptions.value = pickedAvatarOptions.value;
  clearAvatarImage();
  avatarRemoved.value = false;
  isAvatarPickerOpen.value = false;
}

const isSubmittingProfile = ref(false);
const usernameError = ref<string | null>(null);
const checkingUsername = ref(false);

const usernameIcon = computed(() =>
  usernameFieldIcon(profile.username, {
    checking: checkingUsername.value,
    taken: !!usernameError.value
  })
);

const checkUsernameAvailability = useDebounceFn(async (username: string) => {
  const value = username.trim();

  // The username currently owned by the user is always valid
  if ([...value].length < 3 || value === currentUser.value?.username) {
    usernameError.value = null;
    return;
  }

  checkingUsername.value = true;
  const { data, error } = await useApiFetch<{ available: boolean }>('/users/check_username', {
    params: { username: value }
  });

  checkingUsername.value = false;

  if (error.value) {
    usernameError.value = null;
    return;
  }

  usernameError.value = data.value?.available ? null : "Ce nom d'utilisateur est déjà pris";
}, 700);

watch(
  () => profile.username,
  (username) => checkUsernameAvailability(username)
);

// Watches the saved values, not the user object: saving another card reloads the user,
// which must not reset the changes not saved yet in this one
watch(
  [
    () => currentUser.value?.lastname,
    () => currentUser.value?.firstname,
    () => currentUser.value?.email,
    () => currentUser.value?.username,
    () => currentUser.value?.show_real_name
  ],
  ([lastname, firstname, email, username, showRealName]) => {
    if (!currentUser.value) return;

    profile.showRealName = !!showRealName;
    profile.lastname = lastname ?? '';
    profile.firstname = firstname ?? '';
    profile.email = email ?? '';
    profile.username = username ?? '';
  },
  { immediate: true }
);

function handleAvatarChange(event: Event) {
  if (!selectAvatarImage(event)) return;

  avatarRemoved.value = false;
  avatarOptions.value = null;
}

function removeAvatar() {
  clearAvatarImage();
  avatarOptions.value = null;
  avatarRemoved.value = true;
}

async function handleProfileSubmit(event: FormSubmitEvent<ProfileFormState>) {
  if (usernameError.value || checkingUsername.value) return;

  isSubmittingProfile.value = true;
  const toastId = toast.loading('Mise à jour du profil…');
  const emailChanged = event.data.email !== currentUser.value?.email;

  const success = await authStore.updateProfile({
    firstname: event.data.firstname,
    lastname: event.data.lastname,
    username: event.data.username,
    email: event.data.email,
    showRealName: event.data.showRealName,
    avatarFile: avatarFile.value,
    avatarOptions: avatarOptions.value,
    removeAvatar: avatarRemoved.value
  });

  isSubmittingProfile.value = false;

  if (success) {
    clearAvatarImage();
    avatarOptions.value = null;
    avatarRemoved.value = false;
  }

  toast.update(
    toastId,
    success
      ? { type: 'success', title: 'Profil mis à jour' }
      : { type: 'error', title: 'Impossible de mettre à jour le profil' }
  );

  // The email only changes once the code sent to the new one is confirmed: asked for right away
  if (success && emailChanged && currentUser.value?.unconfirmed_email) {
    isEmailChangeModalOpen.value = true;
  }
}

// Email change: the new email waits for the code sent to it
const isEmailChangeModalOpen = ref(false);
const isCancellingEmailChange = ref(false);

function handleEmailChangeConfirmed(user: User) {
  isEmailChangeModalOpen.value = false;
  authStore.setCurrentUser(user);
  toast.success('Adresse email mise à jour');
}

async function cancelEmailChange() {
  isCancellingEmailChange.value = true;
  const success = await authStore.cancelEmailChange();
  isCancellingEmailChange.value = false;

  if (!success) toast.error("Impossible d'annuler le changement d'adresse email");
}

// Visible content
const hiddenContent = ref<HiddenContent>({});
const isSubmittingContent = ref(false);

// Compared by value, for the same reason as the profile information
watch(
  () => JSON.stringify(currentUser.value?.hidden_content ?? {}),
  () => {
    hiddenContent.value = { ...currentUser.value?.hidden_content };
  },
  { immediate: true }
);

async function handleContentSubmit() {
  isSubmittingContent.value = true;
  const error = await authStore.updateHiddenContent(hiddenContent.value);
  isSubmittingContent.value = false;

  if (error) toast.error(error);
  else toast.success('Préférences de contenu mises à jour');
}

// Mot de passe
const passwordSchema = object({
  currentPassword: string().required('Ce champ est requis'),
  password: string()
    .min(6, 'Le mot de passe doit comporter au moins 6 caractères')
    .required('Ce champ est requis'),
  passwordConfirmation: string()
    .oneOf([yupRef('password')], 'Les mots de passe ne correspondent pas')
    .required('Ce champ est requis')
});

type PasswordFormState = InferType<typeof passwordSchema>;

const passwordForm = ref<Form<typeof passwordSchema> | null>(null);
const password = reactive<PasswordFormState>({
  currentPassword: '',
  password: '',
  passwordConfirmation: ''
});
const isSubmittingPassword = ref(false);

async function handlePasswordSubmit(event: FormSubmitEvent<PasswordFormState>) {
  isSubmittingPassword.value = true;

  const success = await authStore.updatePassword({
    currentPassword: event.data.currentPassword,
    password: event.data.password,
    passwordConfirmation: event.data.passwordConfirmation
  });

  isSubmittingPassword.value = false;

  if (success) toast.success('Mot de passe mis à jour');
  else toast.error('Impossible de mettre à jour le mot de passe');

  if (success) {
    password.currentPassword = '';
    password.password = '';
    password.passwordConfirmation = '';
    passwordForm.value?.clear();
  }
}
</script>

<template>
  <div class="space-y-6 max-lg:py-4">
    <h1 class="text-2xl font-bold">Paramètres du profil</h1>

    <div class="border-border bg-surface-elevated rounded-xl border p-6">
      <div class="mb-6 flex flex-wrap items-start justify-between gap-4">
        <h2 class="text-lg font-bold">Informations personnelles</h2>
        <p class="text-sm text-gray-300">Configurez l'identité globale de votre profil public</p>
      </div>

      <UForm
        ref="profileForm"
        :schema="profileSchema"
        :state="profile"
        class="space-y-6"
        @submit="handleProfileSubmit"
      >
        <div class="flex flex-wrap items-center gap-4">
          <div class="relative shrink-0">
            <UAvatar
              :src="avatarSrc"
              :alt="currentUser?.username ?? ''"
              :text="nameInitials(currentUser?.username ?? '')"
              :as="{ img: 'img' }"
              :ui="{ root: 'size-16 text-2xl uppercase' }"
            />
            <span
              class="bg-primary border-surface-elevated absolute -right-1 -bottom-1 flex h-6 w-6 items-center justify-center rounded-full border-2"
            >
              <UIcon name="lucide:camera" class="h-3 w-3 text-white" />
            </span>
          </div>

          <div class="flex flex-wrap items-center gap-3">
            <UButton type="button" @click="openAvatarPicker">Télécharger une image</UButton>
            <UButton
              type="button"
              color="neutral"
              variant="outline"
              icon="lucide:smile"
              class="p-3"
              @click="openAvatarGenerator"
            >
              Choisir un avatar
            </UButton>
            <UButton v-if="!!avatarSrc" type="button" color="neutral" @click="removeAvatar">
              Supprimer
            </UButton>
          </div>

          <input
            ref="avatarInput"
            type="file"
            accept="image/jpg, image/jpeg, image/png, image/webp"
            class="hidden"
            @change="handleAvatarChange"
          />

          <p class="basis-full text-xs text-gray-300">
            JPG, JPEG, PNG ou WEBP recommandés. Taille max 2Mo. Vous pouvez aussi choisir un avatar
            illustré à votre initiale.
          </p>
        </div>

        <UModal
          v-model:open="isAvatarPickerOpen"
          title="Choisissez votre avatar"
          description="Un avatar à votre initiale, que vous pouvez personnaliser."
        >
          <template #body>
            <FormAvatarPicker v-model="pickedAvatarOptions" :seed="avatarSeed" />
          </template>
          <template #footer>
            <div class="flex w-full justify-end gap-3">
              <UButton color="neutral" variant="ghost" @click="isAvatarPickerOpen = false">
                Annuler
              </UButton>
              <UButton :disabled="!pickedAvatarOptions" @click="applyAvatarOptions">
                Utiliser cet avatar
              </UButton>
            </div>
          </template>
        </UModal>

        <div class="grid gap-6 md:grid-cols-2">
          <UFormField label="Prénom" name="firstname">
            <UInput v-model="profile.firstname" class="w-full" />
          </UFormField>

          <UFormField label="Nom" name="lastname">
            <UInput v-model="profile.lastname" class="w-full" />
          </UFormField>

          <div class="flex flex-col gap-3 md:col-span-2">
            <USwitch
              v-model="profile.showRealName"
              label="Afficher mon nom et prénom publiquement"
              description="Ils apparaîtront à la place de votre pseudonyme auprès des autres membres, par exemple sur vos commentaires publics."
            />

            <p class="flex items-start gap-2 text-xs text-gray-300">
              <UIcon name="lucide:info" class="mt-px size-4 shrink-0" aria-hidden="true" />
              <span>
                Votre adresse e-mail n'est jamais rendue publique. Vos nom et prénom, facultatifs,
                ne le sont qu'avec votre accord : tant que l'option ci-dessus est désactivée, les
                autres membres ne voient que votre pseudonyme.
              </span>
            </p>
          </div>

          <UFormField label="Adresse e-mail" name="email">
            <UInput v-model="profile.email" type="email" class="w-full" />
          </UFormField>

          <UFormField label="Pseudonyme" name="username" :error="usernameError || undefined">
            <UInput
              v-model="profile.username"
              class="w-full"
              :loading="checkingUsername"
              trailing
              :trailing-icon="usernameIcon?.icon"
              :ui="{ trailingIcon: usernameIcon?.class }"
            />
          </UFormField>

          <UAlert
            v-if="currentUser?.unconfirmed_email"
            class="md:col-span-2"
            color="warning"
            variant="subtle"
            icon="lucide:mail-warning"
            title="Nouvelle adresse email en attente de confirmation"
            :description="`Saisissez le code envoyé à ${currentUser.unconfirmed_email}. Votre adresse actuelle, ${currentUser.email}, reste utilisée jusque-là.`"
            :actions="[
              {
                label: 'Saisir le code',
                color: 'warning',
                class: 'p-3',
                onClick: () => (isEmailChangeModalOpen = true)
              },
              {
                label: 'Annuler le changement',
                color: 'neutral',
                variant: 'ghost',
                loading: isCancellingEmailChange,
                onClick: cancelEmailChange
              }
            ]"
          />
        </div>

        <div class="flex justify-end">
          <UButton
            type="submit"
            :loading="isSubmittingProfile"
            :disabled="checkingUsername || !!usernameError"
          >
            Sauvegarder
          </UButton>
        </div>
      </UForm>

      <UModal
        v-model:open="isEmailChangeModalOpen"
        title="Confirmez votre nouvelle adresse email"
        :description="`Saisissez le code à 6 chiffres envoyé à ${currentUser?.unconfirmed_email}.`"
      >
        <template #body>
          <FormConfirmationCode
            autofocus
            submit-label="Confirmer ma nouvelle adresse"
            :sent-at="currentUser?.confirmation_sent_at"
            @confirmed="handleEmailChangeConfirmed"
            @resent="authStore.getCurrentUser()"
          />
        </template>
      </UModal>
    </div>

    <div class="border-border bg-surface-elevated rounded-xl border p-6">
      <div class="mb-6 flex flex-wrap items-start justify-between gap-4">
        <h2 class="text-lg font-bold">Contenus affichés</h2>
        <p class="text-sm text-gray-300">
          Masquez les types d'œuvres ou les langues qui ne vous intéressent pas
        </p>
      </div>

      <form class="space-y-6" @submit.prevent="handleContentSubmit">
        <FormContentPreferences v-model="hiddenContent" />

        <p class="text-xs text-gray-300">
          Les œuvres masquées n'apparaissent plus dans le catalogue ni dans la recherche, mais
          restent dans vos listes.
        </p>

        <div class="flex justify-end">
          <UButton type="submit" :loading="isSubmittingContent">Sauvegarder</UButton>
        </div>
      </form>
    </div>

    <div class="border-border bg-surface-elevated rounded-xl border p-6">
      <div class="mb-6 flex flex-wrap items-start justify-between gap-4">
        <h2 class="text-lg font-bold">Modifier le mot de passe</h2>
        <p class="text-sm text-gray-300">Garantissez la sécurité de votre compte</p>
      </div>

      <UForm
        ref="passwordForm"
        :schema="passwordSchema"
        :state="password"
        class="space-y-6"
        @submit="handlePasswordSubmit"
      >
        <FormPasswordInput
          v-model="password.currentPassword"
          label="Mot de passe actuel"
          name="currentPassword"
          auto-complete="current-password"
        />

        <FormPasswordInput
          v-model="password.password"
          label="Nouveau mot de passe"
          name="password"
          auto-complete="new-password"
        />

        <FormPasswordInput
          v-model="password.passwordConfirmation"
          label="Confirmer le nouveau mot de passe"
          name="passwordConfirmation"
          auto-complete="new-password"
        />

        <div class="flex justify-end">
          <UButton type="submit" :loading="isSubmittingPassword">Modifier le mot de passe</UButton>
        </div>
      </UForm>
    </div>
  </div>
</template>
