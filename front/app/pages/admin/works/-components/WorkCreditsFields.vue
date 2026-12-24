<script lang="ts">
import type { CastMember, CrewMember } from '~/types/work';

// A key per row, kept while the rows are edited or removed: the index would move the inputs to the next row
export type KeyedCastMember = CastMember & { _key: number };
export type KeyedCrewMember = CrewMember & { _key: number };
</script>

<script setup lang="ts">
import { crewJobLabels, type CrewJob, type WorkType } from '~/types/work';

const props = defineProps<{ workType: WorkType }>();

// The TMDB or AniList ids of the existing entries are kept untouched: they link the person page
const cast = defineModel<KeyedCastMember[]>('cast', { required: true });
const crew = defineModel<KeyedCrewMember[]>('crew', { required: true });

const nextKey = (rows: { _key: number }[]) => Math.max(-1, ...rows.map((row) => row._key)) + 1;

// Mangas and manhwas have no cast, only authors and artists
const hasCast = computed(() => !['manga', 'manhwa'].includes(props.workType));
const castLabel = computed(() => (props.workType === 'anime' ? 'Seiyuu' : 'Distribution'));

const crewJobsByWorkType: Record<WorkType, CrewJob[]> = {
  movie: ['director'],
  serie: ['creator', 'director'],
  anime: ['director', 'creator'],
  manga: ['author', 'artist'],
  manhwa: ['author', 'artist']
};

const crewJobOptions = computed(() => {
  const preferred = crewJobsByWorkType[props.workType];
  const jobs = [
    ...preferred,
    ...(Object.keys(crewJobLabels) as CrewJob[]).filter((job) => !preferred.includes(job))
  ];
  return jobs.map((job) => ({ label: crewJobLabels[job], value: job }));
});

function addCastMember() {
  cast.value = [
    ...cast.value,
    { name: '', character: null, photo: null, _key: nextKey(cast.value) }
  ];
}

function addCrewMember() {
  crew.value = [
    ...crew.value,
    { name: '', job: crewJobsByWorkType[props.workType][0]!, _key: nextKey(crew.value) }
  ];
}

function updateCastMember(index: number, changes: Partial<CastMember>) {
  cast.value = cast.value.map((member, i) => (i === index ? { ...member, ...changes } : member));
}

function updateCrewMember(index: number, changes: Partial<CrewMember>) {
  crew.value = crew.value.map((member, i) => (i === index ? { ...member, ...changes } : member));
}
</script>

<template>
  <div class="flex flex-col gap-3 md:col-span-2">
    <div class="flex items-center justify-between gap-4">
      <h3 class="text-sm font-semibold">Réalisation et auteurs</h3>
      <UButton size="sm" variant="outline" icon="lucide:plus" @click="addCrewMember">
        Ajouter
      </UButton>
    </div>

    <p v-if="!crew.length" class="text-sm text-gray-300">Aucune personne renseignée.</p>

    <ul class="flex flex-col gap-3">
      <li
        v-for="(member, index) in crew"
        :key="member._key"
        class="border-border grid grid-cols-[minmax(0,1fr)_auto] items-end gap-3 rounded-lg border p-3 md:grid-cols-[minmax(0,1fr)_12rem_auto]"
      >
        <UFormField label="Nom" class="max-md:col-span-2">
          <UInput
            :model-value="member.name"
            placeholder="Ex : Lana Wachowski"
            class="w-full"
            @update:model-value="updateCrewMember(index, { name: String($event) })"
          />
        </UFormField>
        <UFormField label="Rôle">
          <USelect
            :model-value="member.job"
            :items="crewJobOptions"
            class="w-full"
            @update:model-value="updateCrewMember(index, { job: $event as CrewJob })"
          />
        </UFormField>
        <UButton
          color="error"
          variant="ghost"
          icon="lucide:trash-2"
          :aria-label="`Retirer ${member.name || 'cette personne'}`"
          @click="crew = crew.filter((_, i) => i !== index)"
        />
      </li>
    </ul>
  </div>

  <div v-if="hasCast" class="border-border flex flex-col gap-3 border-t pt-6 md:col-span-2">
    <div class="flex items-center justify-between gap-4">
      <h3 class="text-sm font-semibold">{{ castLabel }}</h3>
      <UButton size="sm" variant="outline" icon="lucide:plus" @click="addCastMember">
        Ajouter
      </UButton>
    </div>

    <p v-if="!cast.length" class="text-sm text-gray-300">Aucun acteur renseigné.</p>

    <ul class="flex flex-col gap-3">
      <li
        v-for="(member, index) in cast"
        :key="member._key"
        class="border-border grid grid-cols-[minmax(0,1fr)_auto] items-end gap-3 rounded-lg border p-3 md:grid-cols-[minmax(0,1fr)_minmax(0,1fr)_minmax(0,1fr)_auto]"
      >
        <UFormField label="Nom" class="max-md:col-span-2">
          <UInput
            :model-value="member.name"
            placeholder="Ex : Keanu Reeves"
            class="w-full"
            @update:model-value="updateCastMember(index, { name: String($event) })"
          />
        </UFormField>
        <UFormField label="Personnage" class="max-md:col-span-2">
          <UInput
            :model-value="member.character ?? ''"
            placeholder="Ex : Neo"
            class="w-full"
            @update:model-value="updateCastMember(index, { character: String($event) || null })"
          />
        </UFormField>
        <UFormField label="URL de la photo">
          <UInput
            :model-value="member.photo ?? ''"
            type="url"
            placeholder="https://..."
            class="w-full"
            @update:model-value="updateCastMember(index, { photo: String($event) || null })"
          />
        </UFormField>
        <UButton
          color="error"
          variant="ghost"
          icon="lucide:trash-2"
          :aria-label="`Retirer ${member.name || 'cet acteur'}`"
          @click="cast = cast.filter((_, i) => i !== index)"
        />
      </li>
    </ul>
  </div>
</template>
