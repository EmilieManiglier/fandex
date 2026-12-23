<script setup lang="ts">
const props = withDefaults(
  defineProps<{
    title: string;
    description?: string;
    confirmLabel?: string;
    cancelLabel?: string;
    confirmColor?: 'error' | 'primary' | 'secondary' | 'neutral' | 'success' | 'warning' | 'info';
    icon?: string;
  }>(),
  {
    description: undefined,
    confirmLabel: 'Confirmer',
    cancelLabel: 'Annuler',
    confirmColor: 'error',
    icon: 'humbleicons:exclamation'
  }
);

// The warning style is kept for destructive actions only
const iconClasses = computed(() =>
  props.confirmColor === 'error'
    ? { wrapper: 'border-error bg-error-light/10', icon: 'text-error' }
    : { wrapper: 'border-primary bg-primary/10', icon: 'text-primary' }
);

const emit = defineEmits<{ confirm: [] }>();

const open = defineModel<boolean>('open', { default: false });

function handleConfirm() {
  open.value = false;
  emit('confirm');
}
</script>

<template>
  <UModal v-model:open="open">
    <slot />

    <template #content>
      <div class="p-6">
        <div
          class="flex-center-center mb-6 h-10 w-10 rounded-full border"
          :class="iconClasses.wrapper"
        >
          <UIcon :name="icon" class="h-6 w-6" :class="iconClasses.icon" />
        </div>

        <p class="heading-5 mb-6 font-bold">{{ title }}</p>

        <p v-if="description" class="text-sm">{{ description }}</p>

        <slot name="body" />

        <div class="mt-6 flex items-center gap-4">
          <UButton variant="outline" color="neutral" class="h-fit py-2!" @click="open = false">
            {{ cancelLabel }}
          </UButton>

          <UButton
            variant="outline"
            :color="confirmColor"
            class="h-fit py-2!"
            @click="handleConfirm"
          >
            {{ confirmLabel }}
          </UButton>
        </div>
      </div>
    </template>
  </UModal>
</template>
