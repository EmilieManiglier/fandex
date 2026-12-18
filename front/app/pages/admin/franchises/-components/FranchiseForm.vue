<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { Franchise, FranchiseDetails } from '~/types/franchise';
import { ROUTES } from '~/constants/routeNames';

const props = defineProps<{
  franchise?: Omit<Franchise, 'works'> | null;
}>();

const emit = defineEmits<{
  success: [franchise: FranchiseDetails];
}>();

const schema = object({
  name: string().required('Le nom est requis'),
  slug: string(),
  description: string().ensure(),
  poster: string().url('URL invalide'),
  banner: string().url('URL invalide')
});

type FormState = InferType<typeof schema>;

const isEditMode = computed(() => !!props.franchise);

const deleteModalOpen = ref(false);
const isSubmitting = ref(false);
const submitError = ref('');
const posterFile = ref<File | null>(null);
const bannerFile = ref<File | null>(null);

const form = reactive<FormState>({
  name: '',
  slug: '',
  description: '',
  poster: '',
  banner: ''
});

watch(
  () => props.franchise,
  (franchise) => {
    if (!franchise) return;

    form.name = franchise.name;
    form.slug = franchise.slug;
    form.description = franchise.description ?? '';
    form.poster = franchise.poster ?? '';
    form.banner = franchise.banner ?? '';
  },
  { immediate: true }
);

function formatPayload(data: FormState) {
  const hasFiles = posterFile.value || bannerFile.value;

  if (hasFiles) {
    const formData = new FormData();
    formData.append('name', data.name);
    if (data.slug) formData.append('slug', data.slug);
    if (data.description) formData.append('description', data.description);
    if (posterFile.value) formData.append('poster', posterFile.value);
    if (bannerFile.value) formData.append('banner', bannerFile.value);
    return formData;
  }

  return {
    name: data.name,
    slug: data.slug || undefined,
    description: data.description || undefined,
    poster: data.poster || undefined,
    banner: data.banner || undefined
  };
}

async function handleSubmit(event: FormSubmitEvent<FormState>) {
  isSubmitting.value = true;
  submitError.value = '';

  const apiFetch = useApiFetchRaw();
  const endpoint = isEditMode.value ? `/franchises/${props.franchise!.slug}` : '/franchises';
  const method = isEditMode.value ? 'PUT' : 'POST';

  try {
    const franchise = await apiFetch<FranchiseDetails>(endpoint, {
      method,
      body: formatPayload(event.data)
    });

    toast.success(isEditMode.value ? 'Franchise mise à jour' : 'Nouvelle franchise créée');
    emit('success', franchise);
  } catch (error: unknown) {
    const err = error as { data?: { errors?: string[] } };
    submitError.value = err.data?.errors?.join(', ') ?? 'Erreur lors de la sauvegarde';
  } finally {
    isSubmitting.value = false;
  }
}

async function onDeleteFranchise() {
  if (!props.franchise) return;

  isSubmitting.value = true;
  submitError.value = '';

  try {
    await useApiFetch(`/franchises/${props.franchise.slug}`, { method: 'DELETE' });
    await navigateTo(ROUTES.adminFranchises);
  } catch (error: unknown) {
    const err = error as { data?: { errors?: string[] } };
    submitError.value = err.data?.errors?.join(', ') ?? 'Erreur lors de la suppression';
  } finally {
    isSubmitting.value = false;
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

    <div class="grid grid-cols-1 gap-6 md:grid-cols-2">
      <UFormField label="Nom" name="name" required class="md:col-span-2">
        <UInput v-model="form.name" placeholder="Nom de la franchise" class="w-full" />
      </UFormField>

      <UFormField
        label="Slug"
        name="slug"
        hint="Laissez vide pour auto-générer"
        class="md:col-span-2"
      >
        <UInput v-model="form.slug" placeholder="nom-de-la-franchise" class="w-full" />
      </UFormField>

      <UFormField label="Description" name="description" class="md:col-span-2">
        <LazyFormTextEditor v-model="form.description" />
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
        v-if="franchise"
        v-model:open="deleteModalOpen"
        title="Supprimer cette franchise ?"
        :description="`Êtes-vous sûr de vouloir supprimer ${franchise?.name} ? Cette action est irréversible.`"
        confirm-label="Supprimer"
        @confirm="onDeleteFranchise"
      >
        <UButton color="error" variant="ghost" size="sm">Supprimer</UButton>
      </ConfirmModal>

      <div class="flex grow items-center justify-end gap-6">
        <UButton :to="ROUTES.adminFranchises" variant="ghost">Annuler</UButton>
        <UButton type="submit" :loading="isSubmitting">
          {{ isEditMode ? 'Mettre à jour' : 'Créer' }}
        </UButton>
      </div>
    </div>
  </UForm>
</template>
