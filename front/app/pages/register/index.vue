<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { boolean, object, string, ref as yupRef } from 'yup';
import type { InferType } from 'yup';
import type { Form, FormSubmitEvent } from '@nuxt/ui';
import { useDebounceFn } from '~/composables/useDebounce';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Inscription',
  ogTitle: 'Fandex - Inscription',
  description:
    'Rejoignez Fandex pour suivre vos oeuvres préférées, noter et partager vos avis avec la communauté.',
  ogDescription:
    'Rejoignez Fandex pour suivre vos oeuvres préférées, noter et partager vos avis avec la communauté.'
});

definePageMeta({ path: ROUTES.register, layout: 'auth', showMobilePosters: true });

const { data: term } = await useTerms();

const usernameError = ref<string | null>(null);
const checkingUsername = ref(false);

const checkUsernameAvailability = useDebounceFn(async (username: string) => {
  if (!username || [...username].length < 3) {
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
  username: usernameSchema,
  email: string().email('Email invalide').required('Ce champ est requis'),
  password: string().required('Ce champ est requis'),
  passwordConfirmation: string()
    .required('Ce champ est requis')
    .oneOf([yupRef('password')], 'Les mots de passe doivent correspondre'),
  // Only while terms are in effect, as the API
  termsAccepted: boolean().test(
    'accepted',
    'Vous devez accepter les conditions générales d’utilisation',
    (value) => !term.value || value === true
  )
});

// API attributes in error: the form field, and the subject completing the API message (e.g. "n'est pas valide"),
// or a message of its own. The API never reports a registered email, not to disclose it
const API_ERROR_FIELDS: Record<string, { name: string; subject?: string; message?: string }> = {
  email: { name: 'email', subject: 'Cet email' },
  username: { name: 'username', subject: "Ce nom d'utilisateur" },
  password: { name: 'password', subject: 'Le mot de passe' },
  password_confirmation: { name: 'passwordConfirmation', subject: 'La confirmation' },
  terms_accepted: {
    name: 'termsAccepted',
    message: 'Vous devez accepter les conditions générales d’utilisation'
  }
};

// Devise answers `{ errors: { attribute: [messages] } }`: each message goes under its field
const toFieldErrors = (errors: Record<string, string[]> = {}) =>
  Object.entries(errors).flatMap(([attribute, messages]) => {
    const field = API_ERROR_FIELDS[attribute];
    return field
      ? messages.map((message) => ({
          name: field.name,
          message: field.message ?? `${field.subject} ${message}`
        }))
      : [];
  });

const form = ref<Form<typeof schema> | null>(null);

const registerForm = reactive({
  username: '',
  email: '',
  password: '',
  passwordConfirmation: '',
  termsAccepted: false
});

const usernameIcon = computed(() =>
  usernameFieldIcon(registerForm.username, {
    checking: checkingUsername.value,
    taken: !!usernameError.value
  })
);

watch(
  () => registerForm.username,
  (username) => checkUsernameAvailability(username)
);

async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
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
        password_confirmation: event.data.passwordConfirmation,
        terms_accepted: event.data.termsAccepted
      }
    }
  });

  if (error.value) {
    if (error.value.statusCode === 429) {
      toast.error('Trop de tentatives', { description: 'Veuillez réessayer plus tard.' });
      return;
    }

    const fieldErrors = toFieldErrors(
      (error.value.data as { errors?: Record<string, string[]> } | undefined)?.errors
    );
    form.value?.setErrors(fieldErrors);
    toast.error('Inscription impossible', {
      description: fieldErrors[0]?.message ?? "Erreur lors de l'inscription"
    });
    return;
  }

  // Same answer whether the email is registered or not: the code check comes next in any case
  usePendingConfirmationEmail().value = event.data.email;
  toast.success('Vérifiez vos emails', {
    description: 'Un code de vérification vous a été envoyé.'
  });

  await navigateTo(ROUTES.registerVerification);
}
</script>

<template>
  <div>
    <span class="text-secondary-400 mb-3 inline-block text-xs font-bold uppercase">
      Étape 1 sur 3
    </span>
    <h1 class="heading-1 mb-3 font-bold text-pretty">Créez votre espace</h1>
    <h2 class="mb-8 text-gray-300">
      Centralisez vos listes, favoris et ne manquez aucune de vos prochaines découvertes
    </h2>

    <UForm
      ref="form"
      :schema="schema"
      :state="registerForm"
      class="flex w-full flex-col gap-8"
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
          v-model="registerForm.username"
          type="text"
          placeholder="votre_pseudo"
          class="w-full"
          autocomplete="username"
          :loading="checkingUsername"
          trailing
          :trailing-icon="usernameIcon?.icon"
          :ui="{ trailingIcon: usernameIcon?.class }"
        />
      </UFormField>

      <UFormField label="Email" name="email" class="w-full" required>
        <UInput
          v-model="registerForm.email"
          type="email"
          placeholder="email@exemple.fr"
          class="w-full"
          autocomplete="email"
        />
      </UFormField>

      <div class="flex flex-col gap-8">
        <FormPasswordInput
          v-model="registerForm.password"
          name="password"
          label="Mot de passe"
          required
          auto-complete="new-password"
        />
        <FormPasswordInput
          v-model="registerForm.passwordConfirmation"
          name="passwordConfirmation"
          label="Confirmation du mot de passe"
          required
          auto-complete="new-password"
        />
      </div>

      <UFormField v-if="term" name="termsAccepted">
        <UCheckbox v-model="registerForm.termsAccepted" required>
          <template #label>
            J’ai lu et j’accepte les
            <NuxtLink
              :to="term.document_url"
              target="_blank"
              external
              class="hover:text-secondary underline underline-offset-2"
              >conditions générales d’utilisation</NuxtLink
            >
          </template>
        </UCheckbox>
      </UFormField>

      <UButton type="submit" class="w-full" trailing-icon="lucide:arrow-right">
        Créer mon compte
      </UButton>

      <p class="text-xs text-gray-300">
        Vos données sont utilisées pour gérer votre compte et vous fournir le service. Pour en
        savoir plus et exercer vos droits, consultez notre
        <NuxtLink
          :to="ROUTES.privacyPolicy"
          target="_blank"
          class="hover:text-secondary underline underline-offset-2"
          >politique de confidentialité</NuxtLink
        >.
      </p>
    </UForm>

    <NuxtLink
      :to="ROUTES.login"
      class="link-hover-dotted mx-auto mt-12 mb-4 block w-fit text-sm text-gray-300"
    >
      Déjà un compte ? Se connecter
    </NuxtLink>
  </div>
</template>
