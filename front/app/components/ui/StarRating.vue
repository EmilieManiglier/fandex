<script setup lang="ts">
// Star rating driven by the pointer position over the whole row rather than by one target per half star:
// half stars are too narrow for a finger, and touch devices snap the tap to the full star underneath.
// Tapping or sliding along the stars picks the value, the left half of a star giving its half value.
const props = withDefaults(
  defineProps<{
    modelValue?: number;
    length?: number;
    step?: number;
    disabled?: boolean;
    label?: string;
  }>(),
  { modelValue: 0, length: 10, step: 0.5, disabled: false, label: 'Note' }
);

const emit = defineEmits<{ 'update:modelValue': [value: number] }>();

const row = useTemplateRef<HTMLElement>('row');
const previewValue = ref<number | null>(null);
const isDragging = ref(false);

const displayedValue = computed(() => previewValue.value ?? props.modelValue);
const stars = computed(() => Array.from({ length: props.length }, (_, index) => index + 1));

const starFill = (star: number) => Math.min(Math.max(displayedValue.value - (star - 1), 0), 1);

const clamp = (value: number) => Math.min(Math.max(value, props.step), props.length);

// Measured star by star, so that the gaps between them do not shift the value
function valueAt(clientX: number) {
  const starRects = [...row.value!.children].map((star) => star.getBoundingClientRect());
  const starIndex = starRects.findIndex((rect) => clientX < rect.right);
  if (starIndex === -1) return props.length;

  const rect = starRects[starIndex]!;
  const ratio = Math.min(Math.max((clientX - rect.left) / rect.width, 0), 1);

  return clamp(starIndex + Math.ceil(ratio / props.step) * props.step);
}

function commit(value: number) {
  previewValue.value = null;
  if (value !== props.modelValue) emit('update:modelValue', value);
}

function handlePointerDown(event: PointerEvent) {
  if (props.disabled || event.button !== 0) return;

  isDragging.value = true;
  row.value!.setPointerCapture(event.pointerId);
  previewValue.value = valueAt(event.clientX);
}

// A mouse previews the value on hover, a finger only while it slides along the stars
function handlePointerMove(event: PointerEvent) {
  if (props.disabled || (!isDragging.value && event.pointerType !== 'mouse')) return;

  previewValue.value = valueAt(event.clientX);
}

function handlePointerUp(event: PointerEvent) {
  if (!isDragging.value) return;

  isDragging.value = false;
  commit(valueAt(event.clientX));
}

// A vertical swipe scrolls the page: the browser cancels the pointer, and nothing is saved
function handlePointerCancel() {
  isDragging.value = false;
  previewValue.value = null;
}

function handlePointerLeave() {
  if (!isDragging.value) previewValue.value = null;
}

const KEY_VALUES: Record<string, (value: number) => number> = {
  ArrowRight: (value) => value + props.step,
  ArrowUp: (value) => value + props.step,
  ArrowLeft: (value) => value - props.step,
  ArrowDown: (value) => value - props.step,
  Home: () => props.step,
  End: () => props.length
};

function handleKeydown(event: KeyboardEvent) {
  const nextValue = KEY_VALUES[event.key];
  if (props.disabled || !nextValue) return;

  event.preventDefault();
  commit(clamp(nextValue(props.modelValue)));
}
</script>

<template>
  <div
    ref="row"
    role="slider"
    :tabindex="disabled ? -1 : 0"
    :aria-label="label"
    :aria-valuemin="0"
    :aria-valuemax="length"
    :aria-valuenow="modelValue"
    :aria-valuetext="`${modelValue} sur ${length}`"
    :aria-disabled="disabled || undefined"
    class="focus-visible:outline-warning/50 inline-flex touch-pan-y items-center gap-0.5 rounded-sm outline-none select-none focus-visible:outline-2"
    :class="disabled ? 'cursor-not-allowed opacity-75' : 'cursor-pointer'"
    @pointerdown="handlePointerDown"
    @pointermove="handlePointerMove"
    @pointerup="handlePointerUp"
    @pointercancel="handlePointerCancel"
    @pointerleave="handlePointerLeave"
    @keydown="handleKeydown"
  >
    <span v-for="star in stars" :key="star" class="relative block size-5 shrink-0">
      <UIcon name="i-ph-star" class="text-muted block size-full" />
      <span
        class="text-warning absolute inset-y-0 left-0 overflow-hidden"
        :style="{ width: `${starFill(star) * 100}%` }"
      >
        <UIcon name="i-ph-star-fill" class="block size-5" />
      </span>
    </span>
  </div>
</template>
