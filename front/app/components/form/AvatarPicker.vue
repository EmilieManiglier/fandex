<script setup lang="ts">
import { AVATAR_BACKGROUND_COLORS, AVATAR_EYES_VARIANTS, AVATAR_PRESETS } from '~/constants/avatar';
import type { AvatarOptions } from '~/types/user';

// DiceBear avatar chosen among the presets or customised, null while none is chosen
const avatarOptions = defineModel<AvatarOptions | null>({ required: true });

// seed: the username, DiceBear draws its initial as the mouth.
// previewSrc: avatar shown instead of the DiceBear one, e.g. an image being uploaded
const { seed, previewSrc } = defineProps<{ seed: string; previewSrc?: string }>();

// Customising starts from the chosen avatar, or from the first preset
const baseOptions = computed(() => avatarOptions.value ?? AVATAR_PRESETS[0]!);

const avatarUrl = (options: AvatarOptions) => dicebearAvatarUrl(seed, options);

// The eyes are shown on the chosen background
const eyesThumbnailUrl = (eyesVariant: string) =>
  avatarUrl({ ...baseOptions.value, eyes_variant: eyesVariant });

const choose = (changes: Partial<AvatarOptions>) => {
  avatarOptions.value = { ...baseOptions.value, ...changes };
};

// Radio inputs share a name per picker, as several pickers may be on the same page
const groupName = useId();

// Native radio inputs, visually hidden: the browser handles the arrow keys and the checked state
const optionClass =
  'cursor-pointer rounded-full p-0.5 ring-2 ring-transparent transition hover:ring-border has-checked:ring-primary has-focus-visible:ring-primary-400';
</script>

<template>
  <div class="flex flex-col gap-6">
    <div class="flex flex-wrap items-center gap-4">
      <UAvatar
        :src="previewSrc ?? (avatarOptions ? avatarUrl(avatarOptions) : undefined)"
        :alt="seed"
        :text="nameInitials(seed)"
        :as="{ img: 'img' }"
        :ui="{ root: 'size-16 text-2xl uppercase' }"
      />
      <UButton
        type="button"
        color="neutral"
        variant="outline"
        icon="lucide:dices"
        class="p-3"
        @click="avatarOptions = randomAvatarOptions()"
      >
        Au hasard
      </UButton>
      <slot name="actions" />
    </div>

    <fieldset>
      <legend class="mb-3 text-sm font-bold">Avatars proposés</legend>
      <div class="flex flex-wrap gap-2">
        <label v-for="(preset, index) in AVATAR_PRESETS" :key="index" :class="optionClass">
          <input
            type="radio"
            class="sr-only"
            :name="`${groupName}-preset`"
            :aria-label="`Avatar ${index + 1}`"
            :checked="sameAvatarOptions(preset, avatarOptions)"
            @change="avatarOptions = { ...preset }"
          />
          <img :src="avatarUrl(preset)" alt="" class="size-12 rounded-full" loading="lazy" />
        </label>
      </div>
    </fieldset>

    <fieldset>
      <legend class="mb-3 text-sm font-bold">Yeux</legend>
      <div class="flex flex-wrap gap-2">
        <label v-for="(variant, index) in AVATAR_EYES_VARIANTS" :key="variant" :class="optionClass">
          <input
            type="radio"
            class="sr-only"
            :name="`${groupName}-eyes`"
            :aria-label="`Yeux ${index + 1}`"
            :checked="avatarOptions?.eyes_variant === variant"
            @change="choose({ eyes_variant: variant })"
          />
          <img
            :src="eyesThumbnailUrl(variant)"
            alt=""
            class="size-10 rounded-full"
            loading="lazy"
          />
        </label>
      </div>
    </fieldset>

    <fieldset>
      <legend class="mb-3 text-sm font-bold">Couleur de fond</legend>
      <div class="flex flex-wrap gap-2">
        <label
          v-for="color in AVATAR_BACKGROUND_COLORS"
          :key="color.value"
          :class="optionClass"
          :title="color.label"
        >
          <input
            type="radio"
            class="sr-only"
            :name="`${groupName}-background`"
            :aria-label="color.label"
            :checked="avatarOptions?.background_color === color.value"
            @change="choose({ background_color: color.value })"
          />
          <span class="block size-8 rounded-full" :style="{ backgroundColor: `#${color.value}` }" />
        </label>
      </div>
    </fieldset>
  </div>
</template>
