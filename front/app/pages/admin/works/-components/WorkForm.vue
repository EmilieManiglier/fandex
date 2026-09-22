<script setup lang="ts">
import type { FormSubmitEvent } from '@nuxt/ui';
import { object, string, number, array } from 'yup';
import type { InferType } from 'yup';
import { ROUTES } from '~/constants/routeNames';
import type { Work, Genre } from '~/types/work';
import { workTypeLabels } from '~/types/work';
import type { Franchise } from '~/types/franchise';

type GenreWithId = Genre & { id: number };

const props = defineProps<{
  work?: Work | null;
  genres: GenreWithId[];
  franchises: Franchise[];
}>();

const emit = defineEmits<{
  success: [work: Work];
}>();

const toast = useToast();

const schema = object({
  title: string().required('Le titre est requis'),
  slug: string(),
  work_type: string().required('Le type est requis'),
  status: string().required('Le status est requis'),
  synopsis: string().defined(),
  release_date: string(),
  original_language: string(),
  user_rating: number()
    .transform((value, originalValue) => (originalValue === '' ? null : value))
    .nullable()
    .min(0, 'Min: 0')
    .max(10, 'Max: 10'),
  poster: string().url('URL invalide'),
  banner: string().url('URL invalide'),
  franchise_id: number().nullable(),
  genre_ids: array().of(number().required()).default([]),
  custom_genres: string(),
  alternative_titles_input: string()
});

type FormState = InferType<typeof schema>;

const deleteModalOpen = ref(false);
const posterFile = ref<File | null>(null);
const bannerFile = ref<File | null>(null);

const isEditMode = computed(() => !!props.work);

const languageOptions = computed(() => {
  return Object.entries(countryMap).map(([code, name]) => ({
    label: name,
    value: code
  }));
});

const workTypeOptions = Object.entries(workTypeLabels).map(([value, label]) => ({
  label,
  value
}));

const statusOptions = [
  { label: 'En cours', value: 'ongoing' },
  { label: 'Terminé', value: 'finished' },
  { label: 'Annulé', value: 'cancelled' }
];

const genreOptions = computed(() =>
  props.genres.map((g) => ({
    label: g.name,
    value: g.id
  }))
);

const franchiseOptions = computed(() =>
  props.franchises.map((franchise) => ({
    label: franchise.name,
    value: franchise.id
  }))
);

const selectedFranchiseId = computed({
  get: () => form.franchise_id ?? undefined,
  set: (value: number | undefined) => {
    form.franchise_id = value ?? null;
  }
});

const form = reactive<FormState>({
  title: '',
  slug: '',
  work_type: 'movie',
  status: 'ongoing',
  synopsis: '',
  release_date: '',
  original_language: '',
  user_rating: null,
  poster: '',
  banner: '',
  franchise_id: null,
  genre_ids: [],
  custom_genres: '',
  alternative_titles_input: ''
});

// Initialize form with work data if editing
watch(
  () => props.work,
  (work) => {
    if (!work) return;

    form.title = work.title;
    form.slug = work.slug;
    form.work_type = work.work_type;
    form.status = work.status;
    form.synopsis = work.synopsis ?? '';
    form.release_date = work.release_date ?? '';
    form.original_language = work.original_language ?? '';
    form.user_rating = work.user_rating ?? null;
    form.poster = work.poster ?? '';
    form.banner = work.banner ?? '';
    form.franchise_id = work.franchise?.id ?? null;
    form.genre_ids = work.genres?.map((g) => g.id!).filter(Boolean) ?? [];
    form.alternative_titles_input = work.alternative_titles?.join(', ') ?? '';
  },
  { immediate: true }
);

const isSubmitting = ref(false);
const submitError = ref('');

function formatPayload(event: FormSubmitEvent<FormState>) {
  const alternativeTitles = event.data.alternative_titles_input
    ? event.data.alternative_titles_input
        .split(',')
        .map((t) => t.trim())
        .filter(Boolean)
    : [];

  // Use FormData if files are uploaded
  const hasFiles = posterFile.value || bannerFile.value;

  let body: FormData | Record<string, unknown>;

  if (hasFiles) {
    const formData = new FormData();
    formData.append('title', event.data.title);
    if (event.data.slug) formData.append('slug', event.data.slug);
    formData.append('work_type', event.data.work_type);
    formData.append('status', event.data.status);
    if (event.data.synopsis) formData.append('synopsis', event.data.synopsis);
    if (event.data.release_date) formData.append('release_date', event.data.release_date);
    if (event.data.original_language)
      formData.append('original_language', event.data.original_language);
    if (event.data.poster) formData.append('poster', event.data.poster);
    if (event.data.banner) formData.append('banner', event.data.banner);
    formData.append('franchise_id', event.data.franchise_id?.toString() ?? '');
    event.data.genre_ids?.forEach((id) => formData.append('genre_ids[]', String(id)));
    alternativeTitles.forEach((title) => formData.append('alternative_titles[]', title));
    if (event.data.custom_genres) formData.append('custom_genres', event.data.custom_genres);

    if (posterFile.value) formData.append('poster_image', posterFile.value);
    if (bannerFile.value) formData.append('banner_image', bannerFile.value);

    body = formData;
  } else {
    body = {
      title: event.data.title,
      slug: event.data.slug || undefined,
      work_type: event.data.work_type,
      status: event.data.status,
      synopsis: event.data.synopsis || undefined,
      release_date: event.data.release_date || undefined,
      original_language: event.data.original_language || undefined,
      poster: event.data.poster || undefined,
      banner: event.data.banner || undefined,
      franchise_id: event.data.franchise_id,
      genre_ids: event.data.genre_ids,
      custom_genres: event.data.custom_genres || undefined,
      alternative_titles: alternativeTitles
    };
  }
  return body;
}

async function handleSubmit(event: FormSubmitEvent<FormState>) {
  isSubmitting.value = true;
  submitError.value = '';

  const apiFetch = useApiFetchRaw();
  const endpoint = isEditMode.value ? `/works/${props.work!.slug}` : '/works';
  const method = isEditMode.value ? 'PUT' : 'POST';

  const body = formatPayload(event);

  try {
    let work = await apiFetch<Work>(endpoint, { method, body });

    if (event.data.user_rating != null) {
      work = await apiFetch<Work>(`/works/${work.slug}/rating`, {
        method: 'POST',
        body: { score: event.data.user_rating }
      });
    }

    toast.add({
      title: isEditMode.value ? 'Œuvre mise à jour' : 'Nouvelle œuvre créée',
      color: 'success'
    });
    emit('success', work);
  } catch (error: unknown) {
    const err = error as { data?: { errors?: string[] } };
    submitError.value = err.data?.errors?.join(', ') ?? 'Erreur lors de la sauvegarde';
  } finally {
    isSubmitting.value = false;
  }
}

async function onDeleteWork() {
  if (!props.work) return;

  try {
    await useApiFetch(`/works/${props.work.slug}`, { method: 'DELETE' });
    await navigateTo(ROUTES.adminWorks);
  } catch {
    toast.add({ title: "Impossible de supprimer l'œuvre.", color: 'error' });
  }
}
</script>

<template>
  <UForm
    :schema="schema"
    :state="form"
    class="border-border bg-surface-elevated min-w-0 space-y-6 rounded-lg border p-3"
    @submit="handleSubmit"
  >
    <p v-if="submitError" class="text-error rounded-lg bg-red-500/10 p-3 text-sm">
      {{ submitError }}
    </p>

    <div class="flex flex-col gap-6 md:grid md:grid-cols-2">
      <UFormField label="Titre" name="title" required class="md:col-span-2">
        <UInput v-model="form.title" placeholder="Titre de l'œuvre" class="w-full" />
      </UFormField>

      <UFormField label="Slug" name="slug" hint="Laissez vide pour auto-générer">
        <UInput v-model="form.slug" placeholder="titre-de-l-oeuvre" class="w-full" />
      </UFormField>

      <UFormField label="Type" name="work_type" required>
        <USelect v-model="form.work_type" :items="workTypeOptions" class="w-full" />
      </UFormField>

      <UFormField label="Status" name="status" required>
        <USelect v-model="form.status" :items="statusOptions" class="w-full" />
      </UFormField>

      <UFormField label="Date de sortie" name="release_date">
        <UInput v-model="form.release_date" type="date" class="w-full" />
      </UFormField>

      <UFormField label="Pays original" name="original_language">
        <USelectMenu
          v-model="form.original_language"
          :items="languageOptions"
          value-key="value"
          placeholder="Sélectionnez une langue"
          class="w-full"
        />
      </UFormField>

      <UFormField label="Franchise" name="franchise_id">
        <USelectMenu
          v-model="selectedFranchiseId"
          :items="franchiseOptions"
          value-key="value"
          placeholder="Aucune franchise"
          class="w-full"
        />
      </UFormField>

      <UFormField label="Ma note" name="user_rating" hint="Entre 0 et 10">
        <UInput
          :model-value="form.user_rating ?? undefined"
          type="number"
          step="0.1"
          min="0"
          max="10"
          class="w-full"
          @update:model-value="form.user_rating = Number.isFinite($event) ? $event : null"
        />
      </UFormField>

      <UFormField label="Note globale" name="global_rating">
        <UInput
          :value="(work && work.global_rating) || 0"
          readonly
          type="number"
          step="0.1"
          min="0"
          max="10"
          class="w-full"
        />
      </UFormField>

      <UFormField label="Synopsis" name="synopsis" class="md:col-span-2">
        <FormTextEditor v-model="form.synopsis" />
      </UFormField>

      <UFormField label="Genres" name="genre_ids" class="md:col-span-2">
        <USelectMenu
          v-model="form.genre_ids as number[]"
          :items="genreOptions"
          multiple
          value-key="value"
          placeholder="Sélectionnez les genres"
          class="w-full"
          :search-input="{
            placeholder: 'Rechercher...'
          }"
        />
      </UFormField>

      <UFormField
        label="Nouveaux genres"
        name="custom_genres"
        hint="Séparez par des virgules"
        class="md:col-span-2"
        help="Vous ne trouvez pas le genre que vous cherchez ? Ajoutez-le ici, il sera créé automatiquement."
      >
        <UInput
          v-model="form.custom_genres"
          placeholder="Ex: Action, Aventure, Comédie"
          class="w-full"
        />
      </UFormField>

      <UFormField
        label="Titres alternatifs"
        name="alternative_titles_input"
        hint="Séparez par des virgules"
        class="md:col-span-2"
      >
        <UInput
          v-model="form.alternative_titles_input"
          placeholder="Ex: Titre 1, Titre 2, Titre 3"
          class="w-full"
        />
      </UFormField>

      <div class="flex min-w-0 flex-col gap-6">
        <!-- Poster URL -->
        <UFormField
          label="URL du poster"
          name="poster"
          help="Utilisé uniquement si aucune image n'est uploadée"
        >
          <UInput v-model="form.poster" type="url" placeholder="https://..." class="w-full" />
        </UFormField>

        <div v-if="form.poster" class="flex flex-col gap-2">
          <span class="text-sm text-gray-300">Aperçu poster (URL)</span>
          <img :src="form.poster" alt="Poster preview" class="h-80 w-52 rounded-lg object-cover" />
        </div>

        <!-- Poster Upload -->
        <UFormField label="Ou uploader un poster" name="poster_image" class="w-full">
          <FormUpload v-model="posterFile" />
        </UFormField>
      </div>

      <div class="flex min-w-0 flex-col gap-6">
        <!-- Banner URL -->
        <UFormField
          label="URL de la bannière"
          name="banner"
          help="Utilisé uniquement si aucune image n'est uploadée"
        >
          <UInput v-model="form.banner" type="url" placeholder="https://..." class="w-full" />
        </UFormField>

        <div v-if="form.banner" class="flex flex-col gap-2">
          <span class="text-sm text-gray-300">Aperçu bannière (URL)</span>
          <img
            :src="form.banner"
            alt="Banner preview"
            class="h-80 max-w-full rounded-lg object-cover"
          />
        </div>

        <!-- Banner Upload -->
        <UFormField label="Ou uploader une bannière" name="banner_image">
          <FormUpload v-model="bannerFile" />
        </UFormField>
      </div>
    </div>

    <div class="flex items-center justify-between gap-2">
      <ConfirmModal
        v-if="work"
        v-model:open="deleteModalOpen"
        title="Supprimer cette œuvre ?"
        :description="`Êtes-vous sûr de vouloir supprimer ${work?.title} ? Cette action est irréversible.`"
        confirm-label="Supprimer"
        @confirm="onDeleteWork"
      >
        <UButton color="error" variant="ghost" size="sm">Supprimer</UButton>
      </ConfirmModal>

      <div class="flex grow items-center justify-end gap-6">
        <UButton :to="ROUTES.adminWorks" variant="ghost">Annuler</UButton>

        <UButton type="submit" :loading="isSubmitting">
          {{ isEditMode ? 'Mettre à jour' : 'Créer' }}
        </UButton>
      </div>
    </div>
  </UForm>
</template>
