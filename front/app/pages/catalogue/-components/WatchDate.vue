<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import { CalendarDate, getLocalTimeZone, today, type DateValue } from '@internationalized/date';
import { progressUnitByWorkType, type Work, type WorkWatchDate } from '~/types/work';

// Date on which the user watched (or read) the work. It can be a precise day, a month or only a year,
// since the exact date is often unknown, and it can stay empty.
const props = defineProps<{ work: Work }>();

type Precision = 'date' | 'month' | 'year';

const precisionItems: { label: string; value: Precision }[] = [
  { label: 'Jour', value: 'date' },
  { label: 'Mois', value: 'month' },
  { label: 'Année', value: 'year' }
];

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();

const isReadable = computed(() => progressUnitByWorkType[props.work.work_type] === 'chapter');
const label = computed(() => (isReadable.value ? 'Date de lecture' : 'Date de visionnage'));

const minDate = new CalendarDate(1900, 1, 1);
const maxDate = today(getLocalTimeZone());

const watchDate = ref<WorkWatchDate | null>(null);
const precision = ref<Precision>('date');
const isOpen = ref(false);
const isSaving = ref(false);

function precisionOf(value: WorkWatchDate | null): Precision {
  if (!value || value.day) return 'date';

  return value.month ? 'month' : 'year';
}

// The work is refreshed after other actions (e.g. a rating change): its watch date is the one last saved
watch(
  () => props.work.user_watch_date,
  (value) => {
    watchDate.value = value ?? null;
    precision.value = precisionOf(watchDate.value);
  },
  { immediate: true }
);

// The precision always matches the saved date when the picker opens, even after switching tabs without picking
watch(isOpen, (open) => {
  if (open) precision.value = precisionOf(watchDate.value);
});

const calendarValue = computed(() => {
  const value = watchDate.value;
  return value ? new CalendarDate(value.year, value.month ?? 1, value.day ?? 1) : undefined;
});

const formattedDate = computed(() => {
  const value = watchDate.value;
  if (!value) return null;

  const options: Intl.DateTimeFormatOptions = {
    year: 'numeric',
    ...(value.month && { month: 'long' }),
    ...(value.day && { day: 'numeric' })
  };

  return new Intl.DateTimeFormat('fr-FR', options).format(
    new Date(value.year, (value.month ?? 1) - 1, value.day ?? 1)
  );
});

// Saves are chained, so that responses cannot arrive out of order
let saveQueue = Promise.resolve();

function enqueue(request: () => Promise<void>) {
  saveQueue = saveQueue.then(async () => {
    isSaving.value = true;
    try {
      await request();
    } finally {
      isSaving.value = false;
    }
  });
}

function select(date: DateValue | undefined) {
  if (!date) return;

  const previous = watchDate.value;
  const body: WorkWatchDate = {
    year: date.year,
    month: precision.value === 'year' ? null : date.month,
    day: precision.value === 'date' ? date.day : null
  };

  watchDate.value = body;
  isOpen.value = false;

  enqueue(async () => {
    try {
      watchDate.value = await apiFetch<WorkWatchDate>(`/works/${props.work.slug}/watch_date`, {
        method: 'PUT',
        body
      });
    } catch {
      watchDate.value = previous;
      toast.error(`Impossible d’enregistrer la ${label.value.toLowerCase()}`);
    }
  });
}

function clear() {
  const previous = watchDate.value;
  if (!previous) return;

  watchDate.value = null;

  enqueue(async () => {
    try {
      await apiFetch(`/works/${props.work.slug}/watch_date`, { method: 'DELETE' });
    } catch {
      watchDate.value = previous;
      toast.error(`Impossible de supprimer la ${label.value.toLowerCase()}`);
    }
  });
}
</script>

<template>
  <div class="flex w-full flex-col items-start gap-2">
    <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">{{ label }}</span>

    <p v-if="!currentUser" class="text-sm">
      Connectez-vous pour indiquer quand vous avez {{ isReadable ? 'lu' : 'vu' }} ce contenu
    </p>

    <ClientOnly v-else>
      <div class="flex w-full items-center gap-2">
        <UPopover v-model:open="isOpen" :content="{ align: 'start', sideOffset: 8 }">
          <UButton
            color="neutral"
            variant="outline"
            icon="lucide:calendar"
            :aria-label="`${label} : ${formattedDate ?? 'inconnue'}, modifier`"
            class="min-w-0 flex-1"
            :class="{ 'text-gray-300': !formattedDate }"
          >
            <span class="truncate">{{ formattedDate ?? 'Date inconnue' }}</span>
          </UButton>

          <template #content>
            <div class="flex flex-col gap-3 p-3">
              <UTabs
                v-model="precision"
                :items="precisionItems"
                :content="false"
                size="xs"
                aria-label="Précision de la date"
              />
              <UCalendar
                :key="precision"
                :type="precision"
                :model-value="calendarValue"
                :min-value="minDate"
                :max-value="maxDate"
                :week-starts-on="1"
                prevent-deselect
                locale="fr-FR"
                @update:model-value="select($event as DateValue | undefined)"
              />
            </div>
          </template>
        </UPopover>

        <UButton
          v-if="watchDate"
          color="neutral"
          variant="ghost"
          size="sm"
          icon="lucide:x"
          :aria-label="`Effacer la ${label.toLowerCase()}`"
          @click="clear"
        />
        <UIcon
          v-if="isSaving"
          name="i-lucide-loader-circle"
          class="size-4 shrink-0 animate-spin text-gray-300"
          aria-hidden="true"
        />
      </div>
    </ClientOnly>
  </div>
</template>
