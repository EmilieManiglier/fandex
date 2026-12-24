<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import type { FormSubmitEvent } from '@nuxt/ui';
import { object, string, number, array } from 'yup';
import type { InferType } from 'yup';
import { ROUTES } from '~/constants/routeNames';
import type { Work, Genre, ExternalWork, WorkType, CastMember, CrewMember } from '~/types/work';
import { externalSourceLabels, progressUnitByWorkType, workTypeLabels } from '~/types/work';
import ExternalWorkSearch from './ExternalWorkSearch.vue';
import FormSection from './FormSection.vue';
import WorkCreditsFields from './WorkCreditsFields.vue';
import type { Franchise } from '~/types/franchise';

type GenreWithId = Genre & { id: number };

const props = defineProps<{
  work?: Work | null;
  genres: GenreWithId[];
  franchises: Franchise[];
  works: Work[];
}>();

const emit = defineEmits<{
  success: [work: Work];
}>();

const optionalNumber = () =>
  number()
    .transform((value, originalValue) => (originalValue === '' ? null : value))
    .nullable();

const schema = object({
  title: string().required('Le titre est requis'),
  slug: string(),
  work_type: string().required('Le type est requis'),
  status: string().required('Le status est requis'),
  synopsis: string().defined(),
  release_date: string(),
  release_year: optionalNumber().integer('L’année doit être un entier'),
  original_language: string(),
  user_rating: optionalNumber().min(0, 'Min: 0').max(10, 'Max: 10'),
  poster: string().url('URL invalide'),
  banner: string().url('URL invalide'),
  franchise_id: optionalNumber(),
  parent_work_id: optionalNumber(),
  season_number: optionalNumber(),
  episode_count: optionalNumber().min(0, 'Min: 0'),
  chapter_count: optionalNumber().min(0, 'Min: 0'),
  runtime: optionalNumber()
    .integer('La durée doit être un nombre entier de minutes')
    .min(1, 'Min: 1'),
  unit_count_updated_on: string(),
  genre_ids: array().of(number().required()).default([]),
  custom_genres: string(),
  alternative_titles_input: string(),
  tmdb_id: optionalNumber(),
  tmdb_rating: optionalNumber(),
  anilist_id: optionalNumber(),
  anilist_rating: optionalNumber()
});

type FormState = InferType<typeof schema>;
const deleteModalOpen = ref(false);
// Keeps the next imports from bringing the work back (e.g. a pornographic work missed by the TMDB filters)
const excludeFromImport = ref(false);
// A choice cancelled with the modal must not apply to the next deletion
watch(deleteModalOpen, (open) => {
  if (open) excludeFromImport.value = false;
});
const fixedDate = ref(true);
const posterFile = ref<File | null>(null);
const bannerFile = ref<File | null>(null);

const isEditMode = computed(() => !!props.work);

const languageOptions = getLanguageOptions();

const workTypeOptions = Object.entries(workTypeLabels).map(([value, label]) => ({
  label,
  value
}));

const statusOptions = [
  { label: 'En cours', value: 'ongoing' },
  { label: 'Terminé', value: 'finished' },
  { label: 'Annulé', value: 'cancelled' },
  { label: 'À venir', value: 'upcoming' }
];

const genreOptions = computed(() =>
  props.genres.map((g) => ({
    label: g.name,
    value: g.id
  }))
);

// Franchises created from the select menu, not yet in the franchises loaded by the page
const createdFranchises = ref<Franchise[]>([]);
const isCreatingFranchise = ref(false);

const franchiseOptions = computed(() =>
  [...props.franchises, ...createdFranchises.value].map((franchise) => ({
    label: franchise.name,
    value: franchise.id
  }))
);

const parentWorkOptions = computed(() =>
  props.works
    .filter((candidate) => candidate.id !== props.work?.id)
    .map((candidate) => ({ label: candidate.title, value: candidate.id }))
);

const selectedFranchiseId = computed({
  get: () => form.franchise_id ?? undefined,
  set: (value: number | undefined) => {
    form.franchise_id = value ?? null;
  }
});

async function createFranchise(name: string) {
  isCreatingFranchise.value = true;
  try {
    const franchise = await useApiFetchRaw()<Franchise>('/franchises', {
      method: 'POST',
      body: { name: name.trim() }
    });

    createdFranchises.value.push(franchise);
    form.franchise_id = franchise.id;
    toast.success(`Franchise ${franchise.name} créée`);
  } catch {
    toast.error('Erreur lors de la création de la franchise');
  } finally {
    isCreatingFranchise.value = false;
  }
}

const selectedParentWorkId = computed({
  get: () => form.parent_work_id ?? undefined,
  set: (value: number | undefined) => {
    form.parent_work_id = value ?? null;
    if (form.parent_work_id != null) form.franchise_id = null;
  }
});

const selectedReleaseYear = computed({
  get: () => form.release_year ?? undefined,
  set: (value: number | undefined) => {
    form.release_year = value ?? null;
  }
});

const form = reactive<FormState>({
  title: '',
  work_type: 'movie',
  status: 'ongoing',
  synopsis: '',
  release_date: '',
  release_year: null,
  original_language: '',
  user_rating: null,
  poster: '',
  banner: '',
  franchise_id: null,
  parent_work_id: null,
  season_number: null,
  episode_count: null,
  chapter_count: null,
  runtime: null,
  unit_count_updated_on: '',
  genre_ids: [],
  custom_genres: '',
  alternative_titles_input: '',
  tmdb_id: null,
  tmdb_rating: null,
  anilist_id: null,
  anilist_rating: null
});

const prefilledFrom = ref<ExternalWork | null>(null);

// Mangas and manhwas have no runtime
const hasRuntime = computed(() => !['manga', 'manhwa'].includes(form.work_type));
const runtimeLabel = computed(() =>
  form.work_type === 'movie' ? 'Durée (minutes)' : 'Durée d’un épisode (minutes)'
);

const castMembers = ref<CastMember[]>([]);
const crewMembers = ref<CrewMember[]>([]);
// A season displays the credits (and runtime, when it has none) of its main work: edited on the main work
const isSeason = computed(() => form.parent_work_id != null);

// Values loaded with the work: the runtime and credits are only sent when the admin changed them, since the API
// then keeps them from the next syncs (and a season would otherwise save the ones inherited from its main work)
const initialRuntime = ref<number | null>(null);
const initialCredits = ref('');
const namedOnly = <T extends { name: string }>(people: T[]) =>
  people.map((person) => ({ ...person, name: person.name.trim() })).filter((person) => person.name);
const creditsSnapshot = () =>
  JSON.stringify([namedOnly(castMembers.value), namedOnly(crewMembers.value)]);
const runtimeChanged = computed(() => form.runtime !== initialRuntime.value);
const creditsChanged = computed(
  () => !isSeason.value && creditsSnapshot() !== initialCredits.value
);

const keywords = ref<string[]>([]);
const initialKeywords = ref('[]');
const cleanKeywords = () =>
  [...new Set(keywords.value.map((keyword) => keyword.trim()))].filter(Boolean);
const keywordsChanged = computed(
  () => !isSeason.value && JSON.stringify(cleanKeywords()) !== initialKeywords.value
);

// The number of episodes or chapters of an ongoing work changes: the admin dates it, today by default.
// Today in Paris, the time zone in which the API checks that the date is not in the future
const today = () => new Date().toLocaleDateString('en-CA', { timeZone: 'Europe/Paris' });
const unitCountUnit = computed(() => progressUnitByWorkType[form.work_type as WorkType] ?? null);
const unitCountDateLabel = computed(() =>
  unitCountUnit.value === 'chapter'
    ? 'Nombre de chapitres à jour au'
    : "Nombre d'épisodes à jour au"
);

// The date goes with the count: today when it is entered or changed, cleared along with it
function setUnitCount(key: 'episode_count' | 'chapter_count', value: number) {
  form[key] = Number.isFinite(value) ? value : null;
  form.unit_count_updated_on = form[key] != null ? today() : '';
}

function clearExternalIds() {
  form.tmdb_id = null;
  form.tmdb_rating = null;
  form.anilist_id = null;
  form.anilist_rating = null;
}

// Prefills the form with a work found on TMDB or AniList, the admin can still edit every field
function prefillFromExternal(result: ExternalWork) {
  clearExternalIds();
  form.title = result.title;
  form.work_type = result.work_type;
  form.status = result.status;
  form.synopsis = result.synopsis ?? '';
  form.original_language = result.original_language ?? '';
  form.poster = result.poster ?? '';
  form.banner = result.banner ?? '';
  form.chapter_count = result.chapter_count ?? null;
  form.genre_ids = result.genre_ids;
  form.custom_genres = result.custom_genres.join(', ');
  form.alternative_titles_input = result.alternative_titles.join(', ');
  fixedDate.value = !!result.release_date || result.release_year == null;
  form.release_date = result.release_date ?? '';
  form.release_year = result.release_year ?? null;
  form.tmdb_id = result.tmdb_id ?? null;
  form.tmdb_rating = result.tmdb_rating ?? null;
  form.anilist_id = result.anilist_id ?? null;
  form.anilist_rating = result.anilist_rating ?? null;
  prefilledFrom.value = result;
}

// The work stays prefilled but is created as a manual work, without link to the external API
function unlinkExternalWork() {
  clearExternalIds();
  prefilledFrom.value = null;
}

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
    form.release_year = work.release_year;
    // Same rule as the prefill from an external work: a fixed date unless only the year is known
    fixedDate.value = !!work.release_date || form.release_year == null;
    form.original_language = work.original_language ?? '';
    form.user_rating = work.user_rating ?? null;
    form.poster = work.poster ?? '';
    form.banner = work.banner ?? '';
    // A season displays the franchise of its main work but cannot have one of its own
    form.franchise_id = work.franchise && !work.franchise.inherited ? work.franchise.id : null;
    form.parent_work_id = work.parent_work_id ?? null;
    form.season_number = work.season_number ?? null;
    form.episode_count = work.episode_count ?? null;
    form.chapter_count = work.chapter_count ?? null;
    form.unit_count_updated_on = work.unit_count_updated_on ?? '';
    form.runtime = work.runtime ?? null;
    initialRuntime.value = form.runtime;
    // The slug of the person page is computed by the API, never sent back
    castMembers.value = (work.cast_members ?? []).map(({ slug: _slug, ...member }) => ({
      ...member
    }));
    crewMembers.value = (work.crew_members ?? []).map((member) => ({ ...member }));
    initialCredits.value = creditsSnapshot();
    keywords.value = [...(work.keywords ?? [])];
    initialKeywords.value = JSON.stringify(cleanKeywords());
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
    formData.append('release_date', fixedDate.value ? event.data.release_date || '' : '');
    formData.append('release_year', fixedDate.value ? '' : String(event.data.release_year ?? ''));
    if (event.data.original_language)
      formData.append('original_language', event.data.original_language);
    if (event.data.poster) formData.append('poster', event.data.poster);
    if (event.data.banner) formData.append('banner', event.data.banner);
    formData.append('franchise_id', event.data.franchise_id?.toString() ?? '');
    formData.append('parent_work_id', event.data.parent_work_id?.toString() ?? '');
    if (event.data.season_number != null)
      formData.append('season_number', String(event.data.season_number));
    if (event.data.episode_count != null)
      formData.append('episode_count', String(event.data.episode_count));
    if (event.data.chapter_count != null)
      formData.append('chapter_count', String(event.data.chapter_count));
    formData.append('unit_count_updated_on', event.data.unit_count_updated_on || '');
    event.data.genre_ids?.forEach((id) => formData.append('genre_ids[]', String(id)));
    alternativeTitles.forEach((title) => formData.append('alternative_titles[]', title));
    if (event.data.custom_genres) formData.append('custom_genres', event.data.custom_genres);
    (['tmdb_id', 'tmdb_rating', 'anilist_id', 'anilist_rating'] as const).forEach((key) => {
      if (event.data[key] != null) formData.append(key, String(event.data[key]));
    });

    if (runtimeChanged.value) formData.append('runtime', String(event.data.runtime ?? ''));
    if (creditsChanged.value) {
      formData.append('cast_members', JSON.stringify(namedOnly(castMembers.value)));
      formData.append('crew_members', JSON.stringify(namedOnly(crewMembers.value)));
    }
    if (keywordsChanged.value) formData.append('keywords', JSON.stringify(cleanKeywords()));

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
      release_date: fixedDate.value ? event.data.release_date || null : null,
      release_year: fixedDate.value ? null : event.data.release_year,
      original_language: event.data.original_language || undefined,
      poster: event.data.poster || undefined,
      banner: event.data.banner || undefined,
      franchise_id: event.data.franchise_id,
      parent_work_id: event.data.parent_work_id,
      season_number: event.data.season_number,
      episode_count: event.data.episode_count,
      chapter_count: event.data.chapter_count,
      unit_count_updated_on: event.data.unit_count_updated_on || null,
      genre_ids: event.data.genre_ids,
      custom_genres: event.data.custom_genres || undefined,
      alternative_titles: alternativeTitles,
      tmdb_id: event.data.tmdb_id ?? undefined,
      tmdb_rating: event.data.tmdb_rating ?? undefined,
      anilist_id: event.data.anilist_id ?? undefined,
      anilist_rating: event.data.anilist_rating ?? undefined,
      runtime: runtimeChanged.value ? event.data.runtime : undefined,
      cast_members: creditsChanged.value ? namedOnly(castMembers.value) : undefined,
      crew_members: creditsChanged.value ? namedOnly(crewMembers.value) : undefined,
      keywords: keywordsChanged.value ? cleanKeywords() : undefined
    };
  }
  return body;
}

// A main work with seasons is rated season by season, from the page of each season
const isRatedBySeasons = computed(
  () => !!props.work && !props.work.parent_work && (props.work.seasons?.length ?? 0) > 0
);

async function handleSubmit(event: FormSubmitEvent<FormState>) {
  isSubmitting.value = true;
  submitError.value = '';

  const apiFetch = useApiFetchRaw();
  const endpoint = isEditMode.value ? `/works/${props.work!.slug}` : '/works';
  const method = isEditMode.value ? 'PUT' : 'POST';

  const body = formatPayload(event);
  const toastId = toast.loading(
    isEditMode.value ? 'Mise à jour de l’œuvre…' : 'Création de l’œuvre…'
  );

  try {
    let work = await apiFetch<Work>(endpoint, { method, body });

    if (event.data.user_rating != null && !isRatedBySeasons.value) {
      work = await apiFetch<Work>(`/works/${work.slug}/rating`, {
        method: 'POST',
        body: { score: event.data.user_rating }
      });
    }

    toast.update(toastId, {
      type: 'success',
      title: isEditMode.value ? 'Œuvre mise à jour' : 'Nouvelle œuvre créée'
    });
    emit('success', work);
  } catch (error: unknown) {
    const err = error as { data?: { errors?: string[] } };
    submitError.value = err.data?.errors?.join(', ') ?? 'Erreur lors de la sauvegarde';
    toast.update(toastId, { type: 'error', title: 'Erreur lors de la sauvegarde' });
  } finally {
    isSubmitting.value = false;
  }
}

// Summary of the sections, to reach one directly in this long form
const sections = computed(() =>
  [
    !isEditMode.value && { id: 'work-source', label: 'Source externe' },
    { id: 'work-general', label: 'Informations générales' },
    { id: 'work-genres', label: 'Genres' },
    { id: 'work-synopsis', label: 'Synopsis' },
    (hasRuntime.value || unitCountUnit.value) && { id: 'work-details', label: 'Durée et épisodes' },
    !isSeason.value && { id: 'work-credits', label: 'Casting et équipe' },
    { id: 'work-seasons', label: 'Saisons et franchise' },
    { id: 'work-ratings', label: 'Notes' },
    { id: 'work-visuals', label: 'Visuels' }
  ].filter((section): section is { id: string; label: string } => !!section)
);

async function onDeleteWork() {
  if (!props.work) return;

  try {
    await useApiFetchRaw()(`/works/${props.work.slug}`, {
      method: 'DELETE',
      query: { exclude_from_import: excludeFromImport.value }
    });
    await navigateTo(ROUTES.adminWorks);
  } catch {
    toast.error("Impossible de supprimer l'œuvre.");
  }
}
</script>

<template>
  <UForm :schema="schema" :state="form" class="min-w-0 pb-28" @submit="handleSubmit">
    <div class="lg:grid lg:grid-cols-[12rem_minmax(0,1fr)] lg:gap-10">
      <nav
        aria-label="Sections du formulaire"
        class="lg:border-border sticky top-28 hidden self-start rounded-xl border p-3 lg:block"
      >
        <ul class="flex flex-col gap-1 text-sm">
          <li v-for="section in sections" :key="section.id">
            <a
              :href="`#${section.id}`"
              class="hover:bg-surface-light block rounded-lg px-3 py-2 text-gray-300 transition"
            >
              {{ section.label }}
            </a>
          </li>
        </ul>
      </nav>

      <div class="flex min-w-0 flex-col gap-6">
        <p v-if="submitError" class="text-error rounded-lg bg-red-500/10 p-3 text-sm">
          {{ submitError }}
        </p>

        <FormSection
          v-if="!isEditMode"
          id="work-source"
          title="Source externe"
          description="Pré-remplissez le formulaire depuis TMDB ou AniList, vous pourrez ensuite modifier chaque champ."
        >
          <UFormField label="Type" name="work_type" required>
            <USelect v-model="form.work_type" :items="workTypeOptions" class="w-full" />
          </UFormField>

          <UFormField label="Recherche">
            <ExternalWorkSearch
              :work-type="form.work_type as WorkType"
              @select="prefillFromExternal"
            />
          </UFormField>

          <div
            v-if="prefilledFrom"
            class="bg-surface-dark flex items-center justify-between gap-3 rounded-lg p-3 text-sm md:col-span-2"
          >
            <span>
              Pré-rempli depuis {{ externalSourceLabels[prefilledFrom.source] }} :
              <strong>{{ prefilledFrom.title }}</strong>. L'œuvre sera mise à jour par les
              prochaines synchronisations.
            </span>
            <UButton variant="ghost" size="sm" icon="lucide:unlink" @click="unlinkExternalWork">
              Dissocier
            </UButton>
          </div>
        </FormSection>

        <FormSection id="work-general" title="Informations générales">
          <UFormField label="Titre" name="title" required class="md:col-span-2">
            <UInput v-model="form.title" placeholder="Titre de l'œuvre" class="w-full" />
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

          <UFormField
            label="Slug"
            name="slug"
            hint="Laissez vide pour auto-générer"
            :class="{ 'md:col-span-2': !isEditMode }"
          >
            <UInput v-model="form.slug" placeholder="titre-de-l-oeuvre" class="w-full" />
          </UFormField>

          <UFormField v-if="isEditMode" label="Type" name="work_type" required>
            <USelect v-model="form.work_type" :items="workTypeOptions" class="w-full" />
          </UFormField>

          <UFormField label="Statut" name="status" required>
            <USelect v-model="form.status" :items="statusOptions" class="w-full" />
          </UFormField>

          <UFormField label="Langue d'origine" name="original_language">
            <USelectMenu
              v-model="form.original_language"
              :items="languageOptions"
              value-key="value"
              placeholder="Sélectionnez une langue"
              class="w-full"
            />
          </UFormField>

          <UFormField label="Date de sortie" :name="fixedDate ? 'release_date' : 'release_year'">
            <div class="flex flex-col gap-3">
              <label class="flex items-center gap-2 text-sm">
                <USwitch v-model="fixedDate" />
                <span>Date fixe</span>
              </label>
              <UInput v-if="fixedDate" v-model="form.release_date" type="date" class="w-full" />
              <UInput
                v-else
                v-model.number="selectedReleaseYear"
                type="number"
                step="1"
                placeholder="Année"
                class="w-full"
              />
            </div>
          </UFormField>
        </FormSection>

        <FormSection id="work-genres" title="Genres">
          <UFormField label="Genres" name="genre_ids" class="md:col-span-2">
            <USelectMenu
              v-model="form.genre_ids as number[]"
              :items="genreOptions"
              multiple
              value-key="value"
              placeholder="Sélectionnez les genres"
              class="w-full"
              :search-input="{ placeholder: 'Rechercher...' }"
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
            v-if="!isSeason"
            label="Mots-clés"
            name="keywords"
            hint="Entrée ou virgule pour valider chaque mot-clé"
            class="md:col-span-2"
            help="Précisent les genres, en anglais comme ceux de TMDB et AniList. Une liste modifiée ici n'est plus mise à jour par les synchronisations."
          >
            <UInputTags
              v-model="keywords"
              placeholder="Ex : time travel"
              add-on-blur
              add-on-paste
              class="w-full"
            />
          </UFormField>
        </FormSection>

        <FormSection id="work-synopsis" title="Synopsis">
          <UFormField name="synopsis" class="md:col-span-2">
            <LazyFormTextEditor v-model="form.synopsis" />
          </UFormField>
        </FormSection>

        <FormSection
          v-if="hasRuntime || unitCountUnit"
          id="work-details"
          title="Durée et épisodes"
          description="Une valeur saisie ici n'est plus modifiée par les synchronisations."
        >
          <UFormField
            v-if="hasRuntime"
            :label="runtimeLabel"
            name="runtime"
            :help="
              isSeason
                ? 'Sans durée propre, une saison affiche celle de son œuvre principale.'
                : undefined
            "
            class="md:col-span-2"
          >
            <UInput
              :model-value="form.runtime ?? undefined"
              type="number"
              min="1"
              step="1"
              placeholder="Ex : 120"
              class="w-full md:w-60"
              @update:model-value="form.runtime = Number.isFinite($event) ? $event : null"
            />
          </UFormField>

          <UFormField
            v-if="form.work_type === 'serie' || form.work_type === 'anime'"
            label="Nombre d'épisodes"
            name="episode_count"
          >
            <UInput
              :model-value="form.episode_count ?? undefined"
              type="number"
              min="0"
              class="w-full"
              @update:model-value="setUnitCount('episode_count', $event)"
            />
          </UFormField>

          <UFormField
            v-if="form.work_type === 'manga' || form.work_type === 'manhwa'"
            label="Nombre de chapitres"
            name="chapter_count"
          >
            <UInput
              :model-value="form.chapter_count ?? undefined"
              type="number"
              min="0"
              class="w-full"
              @update:model-value="setUnitCount('chapter_count', $event)"
            />
          </UFormField>

          <UFormField
            v-if="unitCountUnit"
            :label="unitCountDateLabel"
            name="unit_count_updated_on"
            help="Le nombre peut évoluer pour une œuvre en cours. Passe à la date du jour quand le nombre est modifié."
          >
            <UInput
              v-model="form.unit_count_updated_on"
              type="date"
              :max="today()"
              class="w-full"
            />
          </UFormField>
        </FormSection>

        <FormSection
          v-if="!isSeason"
          id="work-credits"
          title="Casting et équipe"
          description="Une liste modifiée ici n'est plus mise à jour par les synchronisations TMDB et AniList."
        >
          <WorkCreditsFields
            v-model:cast="castMembers"
            v-model:crew="crewMembers"
            :work-type="form.work_type as WorkType"
          />
        </FormSection>

        <FormSection id="work-seasons" title="Saisons et franchise">
          <!-- A season follows the franchise of its main work -->
          <UFormField
            v-if="form.parent_work_id == null"
            label="Franchise"
            name="franchise_id"
            class="md:col-span-2"
          >
            <USelectMenu
              v-model="selectedFranchiseId"
              :items="franchiseOptions"
              :loading="isCreatingFranchise"
              value-key="value"
              create-item
              placeholder="Aucune franchise"
              class="w-full"
              @create="createFranchise"
            >
              <template #create-item-label="{ item }">Créer la franchise « {{ item }} »</template>
            </USelectMenu>
          </UFormField>

          <UFormField
            v-if="form.work_type === 'serie' || form.work_type === 'anime'"
            label="Œuvre principale"
            name="parent_work_id"
            :class="{ 'md:col-span-2': form.parent_work_id == null }"
            help="À renseigner si l'œuvre est en plusieurs parties. Indique l'œuvre principale à laquelle elle appartient."
          >
            <USelectMenu
              v-model="selectedParentWorkId"
              :items="parentWorkOptions"
              value-key="value"
              class="w-full"
            />
          </UFormField>

          <UFormField
            v-if="
              form.parent_work_id != null &&
              (form.work_type === 'serie' || form.work_type === 'anime')
            "
            label="Numéro de saison"
            name="season_number"
          >
            <UInput
              :model-value="form.season_number ?? undefined"
              type="number"
              min="0"
              class="w-full"
              @update:model-value="form.season_number = Number.isFinite($event) ? $event : null"
            />
          </UFormField>
        </FormSection>

        <FormSection id="work-ratings" title="Notes">
          <UFormField
            v-if="!isRatedBySeasons"
            label="Ma note"
            name="user_rating"
            hint="Entre 0 et 10"
          >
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

          <UFormField
            label="Note globale"
            name="global_rating"
            help="Note de la communauté Fandex. Non modifiable."
          >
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
        </FormSection>

        <FormSection
          id="work-visuals"
          title="Visuels"
          description="Une image uploadée remplace l'image de l'URL."
        >
          <div class="flex min-w-0 flex-col gap-6">
            <UFormField label="URL du poster" name="poster">
              <UInput v-model="form.poster" type="url" placeholder="https://..." class="w-full" />
            </UFormField>

            <div v-if="form.poster" class="flex flex-col gap-2">
              <span class="text-sm text-gray-300">Aperçu poster (URL)</span>
              <img
                :src="form.poster"
                alt="Aperçu du poster"
                class="h-80 w-52 rounded-lg object-cover"
              />
            </div>

            <UFormField label="Ou uploader un poster" name="poster_image" class="w-full">
              <FormUpload v-model="posterFile" />
            </UFormField>
          </div>

          <div class="flex min-w-0 flex-col gap-6">
            <UFormField label="URL de la bannière" name="banner">
              <UInput v-model="form.banner" type="url" placeholder="https://..." class="w-full" />
            </UFormField>

            <div v-if="form.banner" class="flex flex-col gap-2">
              <span class="text-sm text-gray-300">Aperçu bannière (URL)</span>
              <img
                :src="form.banner"
                alt="Aperçu de la bannière"
                class="h-80 max-w-full rounded-lg object-cover"
              />
            </div>

            <UFormField label="Ou uploader une bannière" name="banner_image">
              <FormUpload v-model="bannerFile" />
            </UFormField>
          </div>
        </FormSection>
      </div>
    </div>

    <!-- Above the mobile tab bar, at the bottom of the screen from 1024px -->
    <div
      class="bg-surface-elevated/95 border-border fixed inset-x-0 bottom-[calc(4rem+env(safe-area-inset-bottom))] z-40 border-t backdrop-blur lg:bottom-0"
    >
      <div class="app-container flex items-center justify-between gap-2 py-3!">
        <ConfirmModal
          v-if="work"
          v-model:open="deleteModalOpen"
          title="Supprimer cette œuvre ?"
          :description="`Êtes-vous sûr de vouloir supprimer ${work?.title} ? Cette action est irréversible.`"
          confirm-label="Supprimer"
          @confirm="onDeleteWork"
        >
          <UButton color="error" variant="ghost" size="sm" icon="lucide:trash-2">
            Supprimer
          </UButton>

          <template v-if="!work.parent_work_id" #body>
            <UCheckbox
              v-model="excludeFromImport"
              label="Ne plus importer cette œuvre depuis TMDB ou AniList"
              class="mt-4"
            />
          </template>
        </ConfirmModal>

        <div class="flex grow items-center justify-end gap-3 md:gap-6">
          <UButton :to="ROUTES.adminWorks" variant="ghost">Annuler</UButton>

          <UButton type="submit" :loading="isSubmitting">
            {{ isEditMode ? 'Mettre à jour' : 'Créer' }}
          </UButton>
        </div>
      </div>
    </div>
  </UForm>
</template>
