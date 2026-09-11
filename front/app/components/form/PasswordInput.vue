<script setup lang="ts">
defineProps<{
  modelValue: string;
  label: string;
  name: string;
  required?: boolean;
  autoComplete?: 'new-password' | 'current-password';
}>();

defineEmits<{
  (e: 'update:model-value', value: string): void;
}>();

const showPassword = ref(false);
</script>

<template>
  <UFormField :label="label" :name="name" class="w-full" :required="required">
    <UInput
      :model-value="modelValue"
      :type="showPassword ? 'text' : 'password'"
      placeholder="********"
      class="w-full"
      :autocomplete="autoComplete"
      icon="lucide:lock-keyhole"
      :ui="{ base: 'pl-10!' }"
      @update:model-value="$emit('update:model-value', $event)"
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
</template>
