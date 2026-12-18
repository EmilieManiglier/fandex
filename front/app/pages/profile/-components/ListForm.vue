<script lang="ts" setup>
import { boolean, object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { List } from '~/types/list';

const schema = object({
  name: string()
    .max(70, 'Le nom ne peut pas dépasser 70 caractères')
    .required('Ce champ est requis'),
  description: string().max(75, 'La description ne peut pas dépasser 75 caractères'),
  isPublic: boolean()
});

type ListFormState = InferType<typeof schema>;
type ValidationErrorDetails = Partial<Record<'name' | 'slug', { error: string }[]>>;

const props = defineProps<{
  listToEdit?: List | null;
}>();

const emit = defineEmits<{
  (e: 'created'): void;
  (e: 'updated', list: List): void;
  (e: 'close'): void;
}>();

const visibilityOptions = [
  { label: 'Privée', value: false, description: 'Visible uniquement par vous' },
  { label: 'Publique', value: true, description: 'Visible par tous, prochainement' }
];

const listForm = reactive({
  name: '',
  description: '',
  isPublic: false
});

const isSubmitting = ref(false);
const submitError = ref('');
const isEditMode = computed(() => !!props.listToEdit);

watch(
  () => props.listToEdit,
  (nextList) => {
    if (!nextList) {
      listForm.name = '';
      listForm.description = '';
      listForm.isPublic = false;
      return;
    }

    listForm.name = nextList.name;
    listForm.description = nextList.description ?? '';
    listForm.isPublic = nextList.is_public;
  },
  { immediate: true }
);

// The slug is generated from the name, so slug errors are reported as name errors
function validationErrorMessage(details?: ValidationErrorDetails): string | null {
  const nameErrors = details?.name?.map(({ error }) => error) ?? [];
  const slugErrors = details?.slug?.map(({ error }) => error) ?? [];

  if (nameErrors.includes('taken') || slugErrors.includes('taken')) {
    return 'Ce nom est déjà utilisé par une de vos listes.';
  }
  if (slugErrors.includes('blank')) {
    return 'Le nom doit contenir au moins une lettre ou un chiffre.';
  }
  if (nameErrors.includes('reserved') || slugErrors.length) {
    return 'Ce nom est réservé à votre liste de favoris.';
  }
  return null;
}

async function handleSubmit(event: FormSubmitEvent<ListFormState>) {
  submitError.value = '';
  isSubmitting.value = true;

  const endpoint = isEditMode.value ? `/lists/${props.listToEdit?.slug}` : '/lists';
  const method = isEditMode.value ? 'PUT' : 'POST';

  const { data, error } = await useApiFetch<List>(endpoint, {
    method,
    body: {
      name: event.data.name,
      description: event.data.description,
      is_public: event.data.isPublic
    }
  });

  isSubmitting.value = false;

  const errorData = error.value?.data as { error_details?: ValidationErrorDetails } | undefined;
  const validationMessage = validationErrorMessage(errorData?.error_details);
  if (error.value?.statusCode === 422 && validationMessage) {
    submitError.value = validationMessage;
    return;
  }

  if (error.value || !data.value) {
    submitError.value = isEditMode.value
      ? 'Impossible de modifier la liste. Veuillez réessayer.'
      : 'Impossible de créer la liste. Veuillez réessayer.';
    return;
  }

  if (isEditMode.value) {
    emit('updated', data.value);
    return;
  }

  emit('created');

  listForm.name = '';
  listForm.description = '';
  listForm.isPublic = false;
}
</script>

<template>
  <div class="min-h-0 overflow-y-auto p-4">
    <h2 class="title-md mb-6 font-bold">
      {{ isEditMode ? 'Modifier la liste' : 'Nouvelle liste' }}
    </h2>

    <UForm
      :schema="schema"
      :state="listForm"
      @submit="handleSubmit"
      class="flex w-full flex-col gap-6"
    >
      <p v-if="submitError" class="text-error text-sm">{{ submitError }}</p>

      <UFormField label="Nom" name="name" class="w-full" help="max: 70 caractères">
        <UInput placeholder="Nom de la liste" class="w-full" v-model="listForm.name" />
      </UFormField>

      <UFormField
        label="Description (facultatif)"
        name="description"
        class="w-full"
        help="max: 75 caractères"
      >
        <UTextarea
          placeholder="Description de la liste"
          class="w-full"
          v-model="listForm.description"
        />
      </UFormField>

      <UFormField label="Visibilité" name="isPublic" class="w-full">
        <URadioGroup
          v-model="listForm.isPublic"
          :items="visibilityOptions"
          size="lg"
          :ui="{ item: 'my-2' }"
        />

        <!-- Sharing lists is not available yet: a public list stays visible to its owner only -->
        <UAlert
          class="mt-3"
          color="info"
          variant="subtle"
          icon="lucide:info"
          title="Le partage de listes arrive bientôt"
          description="En attendant, vos listes ne sont visibles que par vous, même publiques."
          :ui="{ root: 'p-3', title: 'text-sm', description: 'text-xs' }"
        />
      </UFormField>

      <div class="flex justify-end gap-3">
        <UButton color="neutral" variant="outline" @click="$emit('close')"> Annuler </UButton>

        <UButton
          type="submit"
          :loading="isSubmitting"
          :disabled="isSubmitting"
          class="btn-primary h-fit py-2!"
        >
          {{ isEditMode ? 'Enregistrer' : 'Créer' }}
        </UButton>
      </div>
    </UForm>
  </div>
</template>
