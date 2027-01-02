<script lang="ts" setup>
import type { DropdownMenuItem } from '@nuxt/ui';
import type { WorkComment } from '~/types/work';
import CommentContent from './CommentContent.vue';

const props = defineProps<{
  comment: WorkComment;
  isOwn: boolean;
  editing: boolean;
  canReport: boolean;
  reported: boolean;
}>();

const emit = defineEmits<{ edit: []; delete: []; report: []; 'toggle-visibility': [] }>();

const isSpoilerRevealed = ref(false);
const isConfirmingDelete = ref(false);

// The author already knows the content of their own spoiler
const isSpoilerHidden = computed(
  () => props.comment.spoiler && !props.isOwn && !isSpoilerRevealed.value
);
const authorName = computed(() => (props.comment.author ? displayName(props.comment.author) : ''));
const isEdited = computed(() => props.comment.updated_at !== props.comment.created_at);

const formatDate = (date: string) => new Date(date).toLocaleDateString('fr-FR');
const fullDate = computed(() =>
  isEdited.value
    ? `${formatDate(props.comment.created_at)}, modifié le ${formatDate(props.comment.updated_at)}`
    : formatDate(props.comment.created_at)
);

const menuItems = computed<DropdownMenuItem[][]>(() => {
  if (!props.isOwn) {
    return [
      [
        {
          label: props.reported ? 'Signalé' : 'Signaler',
          icon: 'lucide:flag',
          disabled: props.reported,
          onSelect: () => emit('report')
        }
      ]
    ];
  }

  const isPublic = props.comment.visibility === 'public';
  return [
    [
      { label: 'Modifier', icon: 'lucide:pencil', onSelect: () => emit('edit') },
      {
        label: isPublic ? 'Rendre privé' : 'Rendre public',
        icon: isPublic ? 'lucide:lock' : 'lucide:globe',
        // A moderated comment can no longer be published
        disabled: !isPublic && props.comment.moderated,
        onSelect: () => emit('toggle-visibility')
      }
    ],
    [
      {
        label: 'Supprimer',
        icon: 'lucide:trash-2',
        color: 'error',
        onSelect: () => (isConfirmingDelete.value = true)
      }
    ]
  ];
});

function confirmDelete() {
  isConfirmingDelete.value = false;
  emit('delete');
}
</script>

<template>
  <li class="border-border flex gap-3.5 border-b py-4.5">
    <UAvatar
      :alt="authorName || undefined"
      :text="authorName ? nameInitials(authorName) : undefined"
      :src="comment.author?.avatar ?? undefined"
      :ui="{ root: 'size-10 min-w-10 min-h-10 border-0 text-base' }"
      class="uppercase"
      aria-hidden="true"
    />

    <div class="min-w-0 flex-1">
      <div class="flex min-h-10 items-center gap-x-2.5 gap-y-1">
        <div class="flex min-w-0 flex-1 flex-wrap items-center gap-x-2.5 gap-y-0.5">
          <span class="text-primary font-semibold">{{ authorName }}</span>
          <span class="text-sm text-gray-400" :title="fullDate">
            <NuxtTime :datetime="comment.created_at" locale="fr-FR" relative />
            <template v-if="isEdited">, modifié</template>
          </span>

          <UBadge
            v-if="isOwn && comment.moderated"
            color="error"
            variant="subtle"
            size="sm"
            icon="lucide:shield-alert"
          >
            Masqué par la modération
          </UBadge>
          <span
            v-else-if="isOwn && comment.visibility === 'private'"
            class="bg-surface-light inline-flex h-6 items-center gap-1.5 rounded-md px-2 text-sm font-medium text-gray-200"
          >
            <UIcon name="lucide:lock" class="size-3.5" aria-hidden="true" />
            Visible par vous seul
          </span>
          <UBadge
            v-if="isOwn && comment.spoiler"
            color="warning"
            variant="subtle"
            size="sm"
            icon="lucide:eye-off"
          >
            Spoiler
          </UBadge>
        </div>

        <UDropdownMenu
          v-if="!editing && (isOwn || canReport)"
          :items="menuItems"
          :content="{ align: 'end' }"
        >
          <UButton
            color="neutral"
            variant="ghost"
            icon="lucide:ellipsis"
            class="size-11 shrink-0 p-0 text-gray-200"
            :aria-label="isOwn ? 'Actions sur mon commentaire' : 'Actions sur ce commentaire'"
          />
        </UDropdownMenu>
      </div>

      <div v-if="editing" class="mt-2">
        <slot name="edit" />
      </div>

      <!-- The content of a hidden spoiler is not rendered at all, so that it cannot be read by mistake -->
      <button
        v-else-if="isSpoilerHidden"
        type="button"
        class="border-border-strong bg-surface-elevated mt-1 flex min-h-11 cursor-pointer items-center gap-2.5 rounded-[10px] border border-dashed px-3.5 text-left text-[0.9375rem] text-gray-200"
        @click="isSpoilerRevealed = true"
      >
        <UIcon name="lucide:eye-off" class="size-4.5 shrink-0" aria-hidden="true" />
        <span>Spoiler masqué. <span class="text-primary font-semibold">Afficher</span></span>
      </button>

      <template v-else>
        <!-- The author already knows the passages they hid -->
        <CommentContent
          :content="comment.content"
          :reveal-spoilers="isOwn"
          class="mt-0.5 max-w-[72ch] leading-relaxed text-gray-200"
        />

        <UButton
          v-if="comment.spoiler && !isOwn"
          class="mt-2 -ml-2"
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
        v-if="isConfirmingDelete"
        role="alert"
        class="border-error/40 bg-error/10 mt-3 flex flex-wrap items-center gap-x-3 gap-y-2 rounded-xl border py-2 ps-4 pe-2"
      >
        <span class="flex-[1_1_200px] text-[0.9375rem]">
          Supprimer définitivement ce commentaire ?
        </span>
        <UButton color="neutral" variant="ghost" class="h-11" @click="isConfirmingDelete = false">
          Annuler
        </UButton>
        <UButton color="error" class="h-11" @click="confirmDelete">Supprimer</UButton>
      </div>
    </div>
  </li>
</template>
