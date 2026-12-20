<script setup lang="ts">
import { object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { LocationQuery } from 'vue-router';
import { ROUTES } from '~/constants/routeNames';
import { contactSubjectLabels, contactSubjects, isContactSubject } from '~/types/contact';

useSeoMeta({
  title: 'Fandex - Contact',
  ogTitle: 'Fandex - Contact',
  description:
    "Contactez l'équipe Fandex : demandez l'ajout d'une œuvre, signalez un problème ou proposez une amélioration.",
  ogDescription:
    "Contactez l'équipe Fandex : demandez l'ajout d'une œuvre, signalez un problème ou proposez une amélioration."
});

definePageMeta({ path: ROUTES.contact });

const MESSAGE_MAX_LENGTH = 5000;

// Must match the ContactMessage validations of the API
const schema = object({
  name: string()
    .trim()
    .max(100, 'Le nom ne peut pas dépasser 100 caractères')
    .required('Ce champ est requis'),
  email: string().trim().email('Email invalide').required('Ce champ est requis'),
  subject: string().oneOf(contactSubjects).required('Ce champ est requis'),
  workTitle: string()
    .trim()
    .max(200, 'Le titre ne peut pas dépasser 200 caractères')
    .when('subject', {
      is: 'media_request',
      then: (field) => field.required('Ce champ est requis')
    }),
  message: string()
    .trim()
    .min(10, 'Le message doit contenir au moins 10 caractères')
    .max(MESSAGE_MAX_LENGTH, `Le message ne peut pas dépasser ${MESSAGE_MAX_LENGTH} caractères`)
    .required('Ce champ est requis')
});

const route = useRoute();
const router = useRouter();
const { currentUser } = storeToRefs(useAuthStore());
const apiFetch = useApiFetchRaw();

const subjectItems = contactSubjects.map((value) => ({
  value,
  label: contactSubjectLabels[value]
}));

// The searches with no result link here with the subject and the searched title
const subjectFromQuery = (query: LocationQuery) =>
  isContactSubject(query.subject) ? query.subject : 'other';
const workTitleFromQuery = (query: LocationQuery) =>
  typeof query.title === 'string' ? query.title : '';

const contactForm = reactive({
  name: currentUser.value?.username ?? '',
  email: currentUser.value?.email ?? '',
  subject: subjectFromQuery(route.query),
  workTitle: workTitleFromQuery(route.query),
  message: '',
  // Honeypot: hidden to humans, only bots fill it in
  website: ''
});

// The page is reused when a link to it is followed from itself (e.g. from the search bar)
watch(
  () => route.query,
  (query) => {
    contactForm.subject = subjectFromQuery(query);
    contactForm.workTitle = workTitleFromQuery(query);
    messageSent.value = false;
  }
);

const isMediaRequest = computed(() => contactForm.subject === 'media_request');
const loading = ref(false);
const submitError = ref('');
const messageSent = ref(false);

async function handleSubmit(event: FormSubmitEvent<InferType<typeof schema>>) {
  submitError.value = '';
  loading.value = true;

  try {
    await apiFetch('/contact_messages', {
      method: 'POST',
      body: {
        contact_message: {
          name: event.data.name,
          email: event.data.email,
          subject: event.data.subject,
          work_title: isMediaRequest.value ? event.data.workTitle : undefined,
          message: event.data.message,
          website: contactForm.website
        }
      }
    });
    messageSent.value = true;
  } catch (error) {
    submitError.value =
      (error as { statusCode?: number }).statusCode === 429
        ? 'Trop de messages envoyés. Veuillez réessayer plus tard.'
        : "Une erreur est survenue lors de l'envoi. Veuillez réessayer.";
  } finally {
    loading.value = false;
  }
}

function resetForm() {
  // Drops the subject and the title from the URL, so that a reload does not bring them back
  router.replace({ query: {} });
  contactForm.subject = 'other';
  contactForm.workTitle = '';
  contactForm.message = '';
  messageSent.value = false;
}
</script>

<template>
  <section class="app-container py-32">
    <div class="max-w-2xl">
      <p class="text-secondary mb-3 text-sm font-bold uppercase">Contact</p>
      <h1 class="heading-1 mb-3 font-bold text-pretty">Une question, une œuvre manquante ?</h1>

      <div v-if="messageSent" role="status" class="flex flex-col items-start gap-6">
        <p class="text-gray-300">
          Merci, votre message a bien été envoyé ! Nous vous répondrons dès que possible à l'adresse
          <strong>{{ contactForm.email }}</strong>.
        </p>
        <div class="flex flex-wrap gap-3">
          <UButton :to="ROUTES.catalogue" trailing-icon="lucide:arrow-right">
            Retour au catalogue
          </UButton>
          <UButton color="neutral" variant="outline" @click="resetForm">
            Envoyer un autre message
          </UButton>
        </div>
      </div>

      <template v-else>
        <p class="mb-8 text-gray-300">
          Une œuvre manque au catalogue, un problème à signaler ou une idée d'amélioration ?
          Écrivez-nous, nous vous répondrons par email.
        </p>

        <UForm
          :schema="schema"
          :state="contactForm"
          class="flex w-full flex-col gap-6"
          @submit="handleSubmit"
        >
          <span v-if="submitError" class="text-error text-sm" role="alert">
            {{ submitError }}
          </span>

          <div class="grid gap-6 sm:grid-cols-2">
            <UFormField label="Nom" name="name" class="w-full">
              <UInput
                v-model="contactForm.name"
                placeholder="Votre nom ou pseudo"
                class="w-full"
                autocomplete="name"
              />
            </UFormField>

            <UFormField label="Adresse email" name="email" class="w-full">
              <UInput
                v-model="contactForm.email"
                type="email"
                placeholder="email@exemple.fr"
                class="w-full"
                autocomplete="email"
              />
            </UFormField>
          </div>

          <UFormField label="Sujet" name="subject" class="w-full">
            <USelect
              v-model="contactForm.subject"
              :items="subjectItems"
              value-key="value"
              class="w-full"
            />
          </UFormField>

          <UFormField
            v-if="isMediaRequest"
            label="Titre de l'œuvre"
            name="workTitle"
            class="w-full"
            help="Précisez si possible le format (film, série, animé, manga, manhwa) et l'année."
          >
            <UInput
              v-model="contactForm.workTitle"
              placeholder="Ex. : Solo Leveling"
              class="w-full"
            />
          </UFormField>

          <UFormField label="Message" name="message" class="w-full">
            <UTextarea
              v-model="contactForm.message"
              :rows="6"
              :maxlength="MESSAGE_MAX_LENGTH"
              autoresize
              :placeholder="
                isMediaRequest
                  ? 'Donnez-nous quelques détails pour retrouver cette œuvre.'
                  : 'Votre message'
              "
              class="w-full"
            />
          </UFormField>

          <!-- Honeypot: kept out of sight and of the keyboard navigation -->
          <div class="absolute -left-[9999px]" aria-hidden="true">
            <label for="contact-hp-field">Ne pas remplir ce champ</label>
            <!-- Name unknown to the browsers autofill, which would make a real message be dropped -->
            <input
              id="contact-hp-field"
              v-model="contactForm.website"
              type="text"
              name="hp_field"
              tabindex="-1"
              autocomplete="new-password"
            />
          </div>

          <UButton type="submit" class="self-start" trailing-icon="lucide:send" :loading="loading">
            Envoyer le message
          </UButton>
        </UForm>
      </template>
    </div>
  </section>
</template>
