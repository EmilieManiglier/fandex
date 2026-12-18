<script setup lang="ts">
import { CONTENT_LANGUAGES } from '~/constants/contentPreferences';
import { workTypeLabelPlurals, workTypes, type WorkType } from '~/types/work';
import type { ContentLanguage, HiddenContent } from '~/types/user';

// Content the user does not want to see: hidden language groups by work type
const hiddenContent = defineModel<HiddenContent>({ required: true });

const WORK_TYPES = Object.values(workTypes);
const ALL_LANGUAGES = CONTENT_LANGUAGES.map((language) => language.value);

const hiddenLanguagesOf = (workType: WorkType): ContentLanguage[] =>
  hiddenContent.value[workType] ?? [];

const isTypeVisible = (workType: WorkType) =>
  hiddenLanguagesOf(workType).length < ALL_LANGUAGES.length;

const isLanguageVisible = (workType: WorkType, language: ContentLanguage) =>
  !hiddenLanguagesOf(workType).includes(language);

// Work types without hidden language are left out, as the API does
function withHiddenLanguages(workType: WorkType, languages: ContentLanguage[]): HiddenContent {
  const others = Object.fromEntries(
    Object.entries(hiddenContent.value).filter(([key]) => key !== workType)
  ) as HiddenContent;

  return languages.length ? { ...others, [workType]: languages } : others;
}

const withTypeVisible = (workType: WorkType, visible: boolean) =>
  withHiddenLanguages(workType, visible ? [] : ALL_LANGUAGES);

const withLanguageToggled = (workType: WorkType, language: ContentLanguage) =>
  withHiddenLanguages(
    workType,
    isLanguageVisible(workType, language)
      ? [...hiddenLanguagesOf(workType), language]
      : hiddenLanguagesOf(workType).filter((hidden) => hidden !== language)
  );

// At least one content must stay visible, otherwise the catalogue would be empty
const hidesEverything = (content: HiddenContent) =>
  WORK_TYPES.every((workType) => (content[workType]?.length ?? 0) >= ALL_LANGUAGES.length);

const canHideType = (workType: WorkType) => !hidesEverything(withTypeVisible(workType, false));

const canToggleLanguage = (workType: WorkType, language: ContentLanguage) =>
  !hidesEverything(withLanguageToggled(workType, language));

function update(content: HiddenContent) {
  if (!hidesEverything(content)) hiddenContent.value = content;
}
</script>

<template>
  <ul class="flex flex-col gap-3">
    <li
      v-for="workType in WORK_TYPES"
      :key="workType"
      class="border-border rounded-xl border p-4"
      :class="{ 'opacity-60': !isTypeVisible(workType) }"
    >
      <USwitch
        :model-value="isTypeVisible(workType)"
        :label="workTypeLabelPlurals[workType]"
        :disabled="isTypeVisible(workType) && !canHideType(workType)"
        :ui="{ label: 'font-bold' }"
        @update:model-value="update(withTypeVisible(workType, !!$event))"
      />

      <div
        v-if="isTypeVisible(workType)"
        role="group"
        :aria-label="`Langues des ${workTypeLabelPlurals[workType].toLowerCase()}`"
        class="mt-3 flex flex-wrap gap-2"
      >
        <UButton
          v-for="language in CONTENT_LANGUAGES"
          :key="language.value"
          type="button"
          size="xs"
          :color="isLanguageVisible(workType, language.value) ? 'primary' : 'neutral'"
          :variant="isLanguageVisible(workType, language.value) ? 'soft' : 'outline'"
          :icon="isLanguageVisible(workType, language.value) ? 'lucide:check' : 'lucide:eye-off'"
          :aria-pressed="isLanguageVisible(workType, language.value)"
          :disabled="!canToggleLanguage(workType, language.value)"
          @click="update(withLanguageToggled(workType, language.value))"
        >
          {{ language.label }}
        </UButton>
      </div>
    </li>
  </ul>
</template>
