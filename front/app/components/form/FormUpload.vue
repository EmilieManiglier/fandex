<script setup lang="ts">
const MAX_FILE_SIZE = 2 * 1024 * 1024; // 2MB
const ACCEPTED_IMAGE_TYPES = ['image/jpeg', 'image/jpg', 'image/png', 'image/webp'];

const props = withDefaults(
  defineProps<{
    description?: string;
    class?: string;
    previewUrl?: string | null;
    previewAlt?: string;
    ui?: Record<string, string> | undefined;
  }>(),
  {
    description: 'JPG, PNG ou WEBP. 2MB Max.',
    class: 'min-h-48',
    previewUrl: null,
    previewAlt: '',
    ui: undefined
  }
);

const file = defineModel<File | null>({ default: null });

const error = ref<string | null>(null);

function formatBytes(bytes: number, decimals = 2) {
  if (bytes === 0) return '0 Bytes';
  const k = 1024;
  const dm = decimals < 0 ? 0 : decimals;
  const sizes = ['Bytes', 'KB', 'MB', 'GB', 'TB', 'PB', 'EB', 'ZB', 'YB'];
  const i = Math.floor(Math.log(bytes) / Math.log(k));
  return Number.parseFloat((bytes / Math.pow(k, i)).toFixed(dm)) + ' ' + sizes[i];
}

function validateFile(selectedFile: File): boolean {
  error.value = null;

  if (selectedFile.size > MAX_FILE_SIZE) {
    error.value = `Le fichier est trop volumineux. Maximum ${formatBytes(MAX_FILE_SIZE)}.`;
    return false;
  }

  if (!ACCEPTED_IMAGE_TYPES.includes(selectedFile.type)) {
    error.value = 'Format non supporté. Utilisez JPG, PNG ou WEBP.';
    return false;
  }

  return true;
}

function handleFileChange(selectedFile: File | null | undefined) {
  if (!selectedFile) {
    file.value = null;
    error.value = null;
    return;
  }

  if (validateFile(selectedFile)) {
    file.value = selectedFile;
  } else {
    file.value = null;
  }
}
</script>

<template>
  <div class="w-full space-y-2">
    <UFileUpload
      icon="i-lucide-image"
      :description="description"
      accept="image/*"
      position="inside"
      :class="class"
      :highlight="!!error"
      :color="error ? 'error' : 'primary'"
      :ui="{ wrapper: '[&>span>span]:text-gray-100', ...(ui ?? {}) }"
      @update:model-value="handleFileChange"
    >
      <template #leading="{ ui: fileUploadUi }">
        <UAvatar
          v-if="previewUrl && !file"
          :src="previewUrl"
          :alt="previewAlt"
          :class="fileUploadUi.avatar({ class: ui?.avatar })"
        />
        <UAvatar v-else icon="i-lucide-image" :class="fileUploadUi.avatar({ class: ui?.avatar })" />
      </template>
    </UFileUpload>
    <p v-if="error" class="text-error text-sm">{{ error }}</p>
  </div>
</template>
