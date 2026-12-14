<script lang="ts" setup>
import { boolean, object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { List } from '~/types/list';

const schema = object({
  name: string()
    .max(50, 'Le nom ne peut pas dépasser 50 caractères')
    .required('Ce champ est requis'),
  description: string().max(75, 'La description ne peut pas dépasser 75 caractères'),
  isPublic: boolean()
});

type ListFormState = InferType<typeof schema>;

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
  { label: 'Publique', value: true, description: 'Visible par tous' }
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

  if (error.value?.statusCode === 422) {
    submitError.value = 'Ce nom est déjà utilisé par une de vos listes.';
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
  <div class="p-4">
    <h2 class="title-md mb-10 font-bold">
      {{ isEditMode ? 'Modifier la liste' : 'Nouvelle liste' }}
    </h2>

    <UForm
      :schema="schema"
      :state="listForm"
      @submit="handleSubmit"
      class="flex w-full flex-col gap-8"
    >
      <p v-if="submitError" class="text-error text-sm">{{ submitError }}</p>

      <UFormField label="Nom" name="name" class="w-full">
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
      </UFormField>

      <div class="mt-8 flex justify-end gap-3">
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
