<script lang="ts" setup>
import { boolean, object, string } from 'yup';
import type { InferType } from 'yup';
import type { FormSubmitEvent } from '@nuxt/ui';
import type { List } from '~/types/list';

const schema = object({
  name: string().required('Ce champ est requis'),
  description: string().max(255, 'La description ne peut pas dépasser 255 caractères'),
  isPublic: boolean()
});

type ListFormState = InferType<typeof schema>;

const emit = defineEmits<{
  created: [list: List];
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

async function handleSubmit(event: FormSubmitEvent<ListFormState>) {
  submitError.value = '';
  isSubmitting.value = true;

  const { data, error } = await useApiFetch<List>('/lists', {
    method: 'POST',
    body: {
      name: event.data.name,
      description: event.data.description,
      is_public: event.data.isPublic
    }
  });

  isSubmitting.value = false;

  if (error.value || !data.value) {
    submitError.value = 'Impossible de créer la liste. Veuillez réessayer.';
    return;
  }

  emit('created', data.value);

  listForm.name = '';
  listForm.description = '';
  listForm.isPublic = false;
}
</script>

<template>
  <div class="p-4">
    <h2 class="title-md font-bold mb-10">Nouvelle liste</h2>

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

      <UFormField label="Description (facultatif)" name="description" class="w-full">
        <UInput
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

      <UButton
        type="submit"
        :loading="isSubmitting"
        :disabled="isSubmitting"
        class="btn-primary h-fit py-2!"
      >
        Créer
      </UButton>
    </UForm>
  </div>
</template>
