<script lang="ts" setup>
import type { WorkComment } from '~/types/work';
import CommentContent from './CommentContent.vue';

const props = defineProps<{
  comment: WorkComment;
  isOwn: boolean;
  editing: boolean;
  canReport: boolean;
  reported: boolean;
}>();

defineEmits<{ edit: []; delete: []; report: [] }>();

const isSpoilerRevealed = ref(false);

// The author already knows the content of their own spoiler
const isSpoilerHidden = computed(
  () => props.comment.spoiler && !props.isOwn && !isSpoilerRevealed.value
);
const authorName = computed(() => (props.comment.author ? displayName(props.comment.author) : ''));
</script>

<template>
  <article class="border-border bg-surface-elevated relative rounded-lg border p-4">
    <div class="mb-6 flex items-center gap-2">
      <UAvatar
        :alt="authorName || undefined"
        :text="authorName ? nameInitials(authorName) : undefined"
        :src="comment.author?.avatar ?? undefined"
        size="lg"
        class="uppercase"
      />

      <div class="flex flex-col gap-1">
        <span class="font-bold" :class="isOwn ? 'text-primary' : 'text-gray-100'">
          {{ authorName }}
        </span>

        <p class="flex flex-wrap items-center gap-1 text-xs text-gray-300">
          <NuxtTime
            :datetime="comment.created_at"
            locale="fr-FR"
            year="numeric"
            month="numeric"
            day="numeric"
          />
          <template v-if="comment.updated_at !== comment.created_at">
            <span>· modifié le</span>
            <NuxtTime
              :datetime="comment.updated_at"
              locale="fr-FR"
              year="numeric"
              month="numeric"
              day="numeric"
            />
          </template>
        </p>
      </div>
    </div>

    <div v-if="isOwn || comment.spoiler" class="mb-3 flex flex-wrap gap-2">
      <UBadge
        v-if="isOwn && comment.moderated"
        color="error"
        variant="subtle"
        size="sm"
        icon="lucide:shield-alert"
      >
        Masqué par la modération
      </UBadge>
      <UBadge
        v-else-if="isOwn"
        :color="comment.visibility === 'public' ? 'primary' : 'neutral'"
        variant="subtle"
        size="sm"
        :icon="comment.visibility === 'public' ? 'lucide:globe' : 'lucide:lock'"
      >
        {{ comment.visibility === 'public' ? 'Public' : 'Privé' }}
      </UBadge>
      <UBadge
        v-if="comment.spoiler"
        color="warning"
        variant="subtle"
        size="sm"
        icon="lucide:eye-off"
      >
        Spoiler
      </UBadge>
    </div>

    <slot v-if="editing" name="edit" />

    <!-- The content of a hidden spoiler is not rendered at all, so that it cannot be read by mistake -->
    <div
      v-else-if="isSpoilerHidden"
      class="flex-center-center border-border flex-col gap-3 rounded-lg border border-dashed p-4 text-center"
    >
      <p class="text-sm text-gray-300">Ce commentaire contient des spoilers.</p>
      <UButton variant="outline" size="sm" icon="lucide:eye" @click="isSpoilerRevealed = true">
        Afficher le commentaire
      </UButton>
    </div>

    <template v-else>
      <!-- The author already knows the passages they hid -->
      <CommentContent
        :content="comment.content"
        :reveal-spoilers="isOwn"
        class="text-sm leading-relaxed"
      />

      <UButton
        v-if="comment.spoiler && !isOwn"
        class="mt-3 -ml-2"
        color="neutral"
        variant="ghost"
        size="sm"
        icon="lucide:eye-off"
        @click="isSpoilerRevealed = false"
      >
        Masquer à nouveau
      </UButton>
    </template>

    <div
      v-if="!editing && isOwn"
      class="mt-4 -ml-2 flex items-center gap-4 lg:absolute lg:top-0 lg:right-0 lg:mt-2 lg:ml-0"
    >
      <UButton class="shrink-0" variant="ghost" @click="$emit('edit')">Modifier</UButton>
      <UButton class="shrink-0" color="error" variant="ghost" @click="$emit('delete')">
        Supprimer
      </UButton>
    </div>

    <div
      v-else-if="canReport"
      class="mt-4 -ml-2 flex items-center lg:absolute lg:top-0 lg:right-0 lg:mt-2 lg:ml-0"
    >
      <UButton
        class="shrink-0"
        color="neutral"
        variant="ghost"
        size="sm"
        icon="lucide:flag"
        :disabled="reported"
        @click="$emit('report')"
      >
        {{ reported ? 'Signalé' : 'Signaler' }}
      </UButton>
    </div>
  </article>
</template>
