<script setup lang="ts">
import { object, string, ref as yupRef } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import { useDebounceFn } from '~/composables/useDebounce';

type Schema = InferType<typeof schema>;

const toast = useToast();

useSeoMeta({
  title: 'Fandex - Inscription',
  ogTitle: 'Fandex - Inscription',
  description:
    'Rejoignez Fandex pour suivre vos oeuvres préférées, noter et partager vos avis avec la communauté.',
  ogDescription:
    'Rejoignez Fandex pour suivre vos oeuvres préférées, noter et partager vos avis avec la communauté.'
});

const usernameError = ref<string | null>(null);
const checkingUsername = ref(false);

const checkUsernameAvailability = useDebounceFn(async (username: string) => {
  if (!username || username.length < 3) {
    usernameError.value = null;
    return;
  }

  checkingUsername.value = true;
  const { data, error } = await useApiFetch<{ available: boolean }>('/users/check_username', {
    params: { username }
  });

  checkingUsername.value = false;

  if (error.value) {
    usernameError.value = null;
    return;
  }

  usernameError.value = data.value?.available ? null : "Ce nom d'utilisateur est déjà pris";
}, 700);

const schema = object({
  username: string()
    .min(3, "Le nom d'utilisateur doit comporter au moins 3 caractères")
    .max(30, "Le nom d'utilisateur ne peut pas dépasser 30 caractères")
    .required('Ce champ est requis')
    .test('not-only-spaces', "Nom d'utilisateur invalide", (value) =>
      value ? value.trim().length > 0 : true
    )
    .test('no-leading-trailing-spaces', 'Ne doit pas commencer ou finir par un espace', (value) =>
      value ? value === value.trim() : true
    ),
  email: string().email('Email invalide').required('Ce champ est requis'),
  password: string().required('Ce champ est requis'),
  passwordConfirmation: string()
    .required('Ce champ est requis')
    .oneOf([yupRef('password')], 'Les mots de passe doivent correspondre')
});

const loginForm = reactive({
  username: '',
  email: '',
  password: '',
  passwordConfirmation: ''
});

const showPassword = ref(false);

watch(
  () => loginForm.username,
  (username) => checkUsernameAvailability(username)
);

async function handleSubmit(event: FormSubmitEvent<Schema>) {
  if (usernameError.value || checkingUsername.value) {
    return;
  }

  const { error } = await useApiFetch('/users/sign_up', {
    method: 'POST',
    body: {
      user: {
        email: event.data.email,
        username: event.data.username,
        password: event.data.password,
        password_confirmation: event.data.passwordConfirmation
      }
    }
  });

  if (error.value) {
    toast.add({
      title: 'Erreur',
      description: error.value.data?.error || "Erreur lors de l'inscription",
      color: 'error'
    });
    return;
  }

  toast.add({
    title: 'Succès',
    description: 'Votre compte a été créé avec succès.',
    color: 'success'
  });

  await navigateTo('/connexion');
}
</script>

<template>
  <section class="p-4">
    <div
      class="max-w-md mx-auto my-12 bg-(--color-description)/10 rounded-xl p-6 gap-4 flex flex-col items-center border border-(--color-border) shadow-card"
    >
      <h1 class="uppercase text-primary font-bold text-4xl">Fandex</h1>
      <h2 class="text-sm mb-4">Créez votre compte pour suivre vos oeuvres préférées</h2>

      <UForm
        :schema="schema"
        :state="loginForm"
        class="flex flex-col gap-8 w-full"
        @submit="handleSubmit"
      >
        <UFormField
          label="Nom d'utilisateur"
          name="username"
          class="w-full"
          help="Doit être unique et ne peut pas dépasser 30 caractères."
          :error="usernameError || undefined"
          required
        >
          <UInput
            v-model="loginForm.username"
            type="text"
            placeholder="votre_pseudo"
            class="w-full"
            autocomplete="username"
            :loading="checkingUsername"
            trailing
            :trailing-icon="
              loginForm.username.length && !usernameError && !checkingUsername
                ? 'material-symbols:check-rounded'
                : undefined
            "
          />
        </UFormField>

        <UFormField label="Email" name="email" class="w-full" required>
          <UInput
            v-model="loginForm.email"
            type="email"
            placeholder="email@exemple.fr"
            class="w-full"
            autocomplete="email"
          />
        </UFormField>

        <UFormField label="Mot de passe" name="password" class="w-full" required>
          <UInput
            v-model="loginForm.password"
            :type="showPassword ? 'text' : 'password'"
            placeholder="********"
            class="w-full"
            autocomplete="new-password"
          >
            <template #trailing>
              <UButton
                color="neutral"
                variant="link"
                size="sm"
                :icon="showPassword ? 'i-lucide-eye-off' : 'i-lucide-eye'"
                :aria-label="showPassword ? 'Masquer le mot de passe' : 'Afficher le mot de passe'"
                :aria-pressed="showPassword"
                aria-controls="password"
                @click="showPassword = !showPassword"
              />
            </template>
          </UInput>
        </UFormField>

        <UFormField
          label="Confirmation du mot de passe"
          name="passwordConfirmation"
          class="w-full"
          required
        >
          <UInput
            v-model="loginForm.passwordConfirmation"
            :type="showPassword ? 'text' : 'password'"
            placeholder="********"
            class="w-full"
            autocomplete="new-password"
          >
            <template #trailing>
              <UButton
                color="neutral"
                variant="link"
                size="sm"
                :icon="showPassword ? 'i-lucide-eye-off' : 'i-lucide-eye'"
                :aria-label="showPassword ? 'Masquer le mot de passe' : 'Afficher le mot de passe'"
                :aria-pressed="showPassword"
                aria-controls="passwordConfirmation"
                @click="showPassword = !showPassword"
              />
            </template>
          </UInput>
        </UFormField>

        <UButton type="submit" class="btn-primary w-fit mx-auto">Créer mon compte</UButton>
      </UForm>

      <div class="bg-(--color-description)/50 h-px w-full my-8" />

      <div class="flex items-center gap-2">
        <p class="text-sm">Déjà inscrit ?</p>
        <NuxtLink to="/connexion" class="text-primary font-medium text-sm">Se connecter</NuxtLink>
      </div>
    </div>
  </section>
</template>
