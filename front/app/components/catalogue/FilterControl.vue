<script setup lang="ts">
import type { CatalogueFilter, FilterOption, FilterValue, YearRange } from '~/types/catalogue';

const {
  filter,
  options,
  counts = null,
  optionsLimit = null
} = defineProps<{
  filter: CatalogueFilter;
  options: FilterOption[];
  // Number of works per option: options without any work are greyed out
  counts?: Record<string, number> | null;
  // Options shown before "Afficher plus", all of them when omitted
  optionsLimit?: number | null;
}>();
const value = defineModel<FilterValue>({ required: true });

const optionSearch = ref('');
const showAllOptions = ref(false);
const currentYear = new Date().getFullYear();
// A list only holds a few works: most catalogue options would match none of them
const scope = useCatalogueScope();

const selectedValues = computed(() => (value.value as string[] | null) ?? []);

function isSelected(optionValue: string): boolean {
  return filter.selection === 'multiple'
    ? selectedValues.value.includes(optionValue)
    : value.value === optionValue;
}

const offeredOptions = computed(() =>
  scope ? options.filter((option) => !isDisabled(option.value, isSelected(option.value))) : options
);

const visibleOptions = computed(() => {
  const term = normalizeForSearch(optionSearch.value.trim());
  return term
    ? offeredOptions.value.filter((option) => normalizeForSearch(option.label).includes(term))
    : offeredOptions.value;
});

const isTruncated = computed(
  () =>
    optionsLimit !== null &&
    !showAllOptions.value &&
    !optionSearch.value.trim() &&
    visibleOptions.value.length > optionsLimit
);
const displayedOptions = computed(() =>
  isTruncated.value
    ? visibleOptions.value.filter(
        (option, index) => index < optionsLimit! || isSelected(option.value)
      )
    : visibleOptions.value
);
const hiddenOptionsCount = computed(
  () => visibleOptions.value.length - displayedOptions.value.length
);
const canCollapse = computed(
  () =>
    optionsLimit !== null &&
    showAllOptions.value &&
    !optionSearch.value.trim() &&
    visibleOptions.value.length > optionsLimit
);
const yearRange = computed(() => (value.value as YearRange | null) ?? { from: null, to: null });

function countOf(optionValue: string): number | null {
  return counts ? (counts[optionValue] ?? 0) : null;
}

function isDisabled(optionValue: string, selected: boolean): boolean {
  return countOf(optionValue) === 0 && !selected;
}

function toggleOption(optionValue: string, checked: boolean) {
  value.value = checked
    ? [...selectedValues.value, optionValue]
    : selectedValues.value.filter((item) => item !== optionValue);
}

const radioItems = computed(() => [
  { value: '', label: 'Tous', disabled: false },
  ...offeredOptions.value.map((option) => ({
    ...option,
    disabled: isDisabled(option.value, value.value === option.value)
  }))
]);

function setYear(bound: keyof YearRange, input: string | number) {
  const year = Number(input);
  value.value = {
    ...yearRange.value,
    [bound]: input !== '' && Number.isInteger(year) ? year : null
  };
}
</script>

<template>
  <div>
    <template v-if="filter.selection === 'multiple'">
      <UInput
        v-if="filter.searchable"
        v-model="optionSearch"
        icon="lucide:search"
        :placeholder="`Rechercher ${filter.label.toLowerCase()}…`"
        :aria-label="`Rechercher dans les options ${filter.label}`"
        size="sm"
        class="mb-2 w-full"
        :ui="{ base: 'pl-8!' }"
      />

      <ul class="flex flex-col">
        <li
          v-for="option in displayedOptions"
          :key="option.value"
          :class="{ 'opacity-40': isDisabled(option.value, selectedValues.includes(option.value)) }"
        >
          <UCheckbox
            :model-value="selectedValues.includes(option.value)"
            :disabled="isDisabled(option.value, selectedValues.includes(option.value))"
            :ui="{
              root: 'min-h-11 items-center rounded-lg px-2 hover:bg-gray-100/5 lg:min-h-9',
              wrapper: 'w-full',
              label: 'flex w-full items-center justify-between gap-2 text-sm'
            }"
            @update:model-value="toggleOption(option.value, !!$event)"
          >
            <template #label>
              <span>{{ option.label }}</span>
              <span
                v-if="countOf(option.value) !== null"
                class="text-xs text-gray-400 tabular-nums"
              >
                {{ countOf(option.value) }}
              </span>
            </template>
          </UCheckbox>
        </li>
        <li v-if="!visibleOptions.length" class="px-2 py-3 text-sm text-gray-300">
          Aucune option ne correspond.
        </li>
      </ul>

      <UButton
        v-if="isTruncated && hiddenOptionsCount > 0"
        color="neutral"
        variant="link"
        size="sm"
        trailing-icon="lucide:chevron-down"
        class="mt-1 min-h-11 px-2"
        @click="showAllOptions = true"
      >
        Afficher {{ hiddenOptionsCount }} de plus
      </UButton>
      <UButton
        v-else-if="canCollapse"
        color="neutral"
        variant="link"
        size="sm"
        trailing-icon="lucide:chevron-up"
        class="mt-1 min-h-11 px-2"
        @click="showAllOptions = false"
      >
        Afficher moins
      </UButton>
    </template>

    <URadioGroup
      v-else-if="filter.selection === 'single'"
      :model-value="(value as string | null) ?? ''"
      :items="radioItems"
      :aria-label="filter.label"
      :ui="{
        fieldset: 'gap-0',
        item: 'min-h-11 items-center rounded-lg px-2 hover:bg-gray-100/5 has-disabled:opacity-40 lg:min-h-9',
        wrapper: 'w-full',
        label: 'flex w-full items-center justify-between gap-2 text-sm'
      }"
      @update:model-value="value = $event || null"
    >
      <template #label="{ item }">
        <span>{{ item.label }}</span>
        <span
          v-if="item.value && countOf(item.value) !== null"
          class="text-xs text-gray-400 tabular-nums"
        >
          {{ countOf(item.value) }}
        </span>
      </template>
    </URadioGroup>

    <div v-else-if="filter.selection === 'range'" class="grid grid-cols-2 gap-3">
      <UFormField label="De">
        <UInput
          :model-value="yearRange.from !== null ? String(yearRange.from) : ''"
          type="number"
          inputmode="numeric"
          :min="1900"
          :max="currentYear + 5"
          placeholder="1990"
          class="w-full"
          @update:model-value="setYear('from', $event)"
        />
      </UFormField>
      <UFormField label="À">
        <UInput
          :model-value="yearRange.to !== null ? String(yearRange.to) : ''"
          type="number"
          inputmode="numeric"
          :min="1900"
          :max="currentYear + 5"
          :placeholder="String(currentYear)"
          class="w-full"
          @update:model-value="setYear('to', $event)"
        />
      </UFormField>
    </div>

    <USwitch
      v-else
      :model-value="!!value"
      :label="filter.label"
      :description="filter.description"
      :ui="{ root: 'min-h-11 items-center lg:min-h-9' }"
      @update:model-value="value = $event"
    />
  </div>
</template>
