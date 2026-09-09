<script setup lang="ts">
import { object, string } from 'yup';
import type { InferType } from 'yup';
import type { Form, FormSubmitEvent } from '@nuxt/ui';
import FormUpload from '~/components/form/FormUpload.vue';
import { useDebounceFn } from '~/composables/useDebounce';

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const isOpen = defineModel<boolean>('open', { default: false });

const toast = useToast();

const schema = object({
  firstname: string().required('Ce champ est requis'),
  lastname: string().required('Ce champ est requis'),
  username: string()
    .min(3, "Le nom d'utilisateur doit comporter au moins 3 caractères")
    .max(30, "Le nom d'utilisateur ne peut pas dépasser 30 caractères")
    .required('Ce champ est requis')
    .test('no-leading-trailing-spaces', 'Ne doit pas commencer ou finir par un espace', (value) =>
      value ? value === value.trim() : true
    ),
  email: string().email('Email invalide').required('Ce champ est requis')
});

type ProfileFormState = InferType<typeof schema>;

const form = reactive<ProfileFormState>({
  firstname: '',
  lastname: '',
  username: '',
  email: ''
});

const profileForm = ref<Form<typeof schema> | null>(null);
const avatarFile = ref<File | null>(null);
const isSubmitting = ref(false);
const submitError = ref('');
const usernameError = ref<string | null>(null);
const checkingUsername = ref(false);

const checkUsernameAvailability = useDebounceFn(async (username: string) => {
  const value = username.trim();

  // The username currently owned by the user is always valid
  if (value.length < 3 || value === currentUser.value?.username) {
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
  () => form.username,
  (username) => checkUsernameAvailability(username)
);

const usernameIcon = computed(() => {
  if (checkingUsername.value || form.username.trim().length < 3) return undefined;

  return usernameError.value ? 'material-symbols:close-rounded' : 'material-symbols:check-rounded';
});

function resetForm() {
  const user = currentUser.value;

  form.firstname = user?.firstname ?? '';
  form.lastname = user?.lastname ?? '';
  form.username = user?.username ?? '';
  form.email = user?.email ?? '';
  avatarFile.value = null;
  submitError.value = '';
  usernameError.value = null;
  profileForm.value?.clear();
}

watch(
  () => currentUser.value,
  (user) => {
    if (!user) return;

    resetForm();
  },
  { immediate: true }
);

watch(isOpen, (open) => {
  if (!open) resetForm();
});

async function handleSubmit(event: FormSubmitEvent<ProfileFormState>) {
  if (usernameError.value || checkingUsername.value) return;

  isSubmitting.value = true;
  submitError.value = '';

  const success = await authStore.updateProfile({
    firstname: event.data.firstname,
    lastname: event.data.lastname,
    username: event.data.username,
    email: event.data.email,
    avatarFile: avatarFile.value
  });

  isSubmitting.value = false;

  if (!success) {
    submitError.value = 'Impossible de mettre à jour le profil. Veuillez réessayer.';
    return;
  }

  toast.add({ title: 'Profil mis à jour', color: 'success' });
  isOpen.value = false;
}
</script>

<template>
  <UModal v-model:open="isOpen" :dismissible="false" title="Modifier mon profil">
    <template #body>
      <UForm
        ref="profileForm"
        :schema="schema"
        :state="form"
        class="space-y-6"
        @submit="handleSubmit"
      >
        <p v-if="submitError" class="text-error text-sm">{{ submitError }}</p>

        <UFormField label="Avatar" name="avatar">
          <FormUpload
            v-model="avatarFile"
            :preview-url="currentUser?.avatar"
            :preview-alt="currentUser?.username"
            class="h-52 w-52 shrink-0"
            :ui="{
              base: 'rounded-full w-full h-full',
              avatar: 'w-24 h-24',
              fileLeadingAvatar: 'rounded-full'
            }"
          />
        </UFormField>

        <div class="grid gap-6 md:grid-cols-2">
          <UFormField label="Prénom" name="firstname" required>
            <UInput v-model="form.firstname" class="w-full" />
          </UFormField>

          <UFormField label="Nom" name="lastname" required>
            <UInput v-model="form.lastname" class="w-full" />
          </UFormField>

          <UFormField
            label="Nom d'utilisateur"
            name="username"
            :error="usernameError || undefined"
            required
          >
            <UInput
              v-model="form.username"
              class="w-full"
              :loading="checkingUsername"
              trailing
              :trailing-icon="usernameIcon"
              :ui="{ trailingIcon: usernameError ? 'text-error' : 'text-success' }"
            />
          </UFormField>

          <UFormField label="Email" name="email" required>
            <UInput v-model="form.email" type="email" class="w-full" />
          </UFormField>
        </div>

        <div class="flex justify-end gap-4">
          <UButton variant="ghost" @click="isOpen = false">Annuler</UButton>
          <UButton
            type="submit"
            :loading="isSubmitting"
            :disabled="checkingUsername || !!usernameError"
          >
            Enregistrer
          </UButton>
        </div>
      </UForm>
    </template>
  </UModal>
</template>
