<script lang="ts">
export type CarouselItem = {
  title: string;
  to: string;
  image: string;
  releaseDate: string;
};
</script>

<script setup lang="ts">
const props = defineProps<{ items: CarouselItem[] }>();
const { $viewport } = useNuxtApp();

const SPEED_DRAG = -0.1;
// Beyond this distance, the gesture is a drag and must not open the work
const DRAG_THRESHOLD = 5;

const progress = ref($viewport.isLessThan('tablet') ? 10 : 20);
const startX = ref(0);
const isDown = ref(false);
const dragDistance = ref(0);

const itemsCount = computed(() => props.items.length);
const activeIndex = computed(() => Math.floor((progress.value / 100) * (itemsCount.value - 1)));

const getZIndex = (index: number): number => {
  const count = itemsCount.value;
  return index === activeIndex.value ? count : count - Math.abs(activeIndex.value - index);
};

const getItemStyle = (index: number) => ({
  '--zIndex': getZIndex(index),
  '--active': (index - activeIndex.value) / itemsCount.value
});

const clampProgress = () => {
  progress.value = Math.max(0, Math.min(progress.value, 100));
};

const handleItemClick = (index: number) => {
  progress.value = (index / itemsCount.value) * 100 + 10;
  clampProgress();
};

const handleMouseDown = (e: MouseEvent | TouchEvent) => {
  isDown.value = true;
  dragDistance.value = 0;
  startX.value = e instanceof MouseEvent ? e.clientX : (e.touches?.[0]?.clientX ?? 0);
};

const handleMouseMove = (e: MouseEvent | TouchEvent) => {
  if (!isDown.value) return;

  const x = e instanceof MouseEvent ? e.clientX : (e.touches?.[0]?.clientX ?? 0);

  dragDistance.value += Math.abs(x - startX.value);
  progress.value += (x - startX.value) * SPEED_DRAG;
  startX.value = x;
  clampProgress();
};

const handleLinkClick = (event: MouseEvent) => {
  if (dragDistance.value > DRAG_THRESHOLD) event.preventDefault();
};

const handleMouseUp = () => {
  isDown.value = false;
};

onMounted(() => {
  document.addEventListener('mousedown', handleMouseDown);
  document.addEventListener('mousemove', handleMouseMove);
  document.addEventListener('mouseup', handleMouseUp);
  document.addEventListener('touchstart', handleMouseDown);
  document.addEventListener('touchmove', handleMouseMove);
  document.addEventListener('touchend', handleMouseUp);
});

onUnmounted(() => {
  document.removeEventListener('mousedown', handleMouseDown);
  document.removeEventListener('mousemove', handleMouseMove);
  document.removeEventListener('mouseup', handleMouseUp);
  document.removeEventListener('touchstart', handleMouseDown);
  document.removeEventListener('touchmove', handleMouseMove);
  document.removeEventListener('touchend', handleMouseUp);
});
</script>

<template>
  <div class="carousel">
    <div
      v-for="(item, index) in items"
      :key="`carousel-item-${index}-${item.title}`"
      class="carousel-item"
      :style="getItemStyle(index)"
      @click="handleItemClick(index)"
    >
      <div class="carousel-box">
        <NuxtLink
          :to="item.to"
          class="title group"
          :title="item.title"
          draggable="false"
          @click.stop="handleLinkClick"
        >
          <NuxtTime :datetime="item.releaseDate" year="numeric" class="block text-xs" />
          <span class="title-text group-hover:underline group-focus-visible:underline">
            {{ item.title }}
          </span>
          <span class="mt-2 flex items-center gap-1 text-xs font-semibold">
            Voir la fiche
            <UIcon name="lucide:arrow-right" class="size-3.5" aria-hidden="true" />
          </span>
        </NuxtLink>
        <div class="num">{{ String(index + 1).padStart(2, '0') }}</div>
        <img :src="item.image" :alt="item.title" />
      </div>
    </div>
  </div>
</template>

<style scoped>
.carousel {
  position: relative;
  z-index: 1;
  height: 100vh;
  overflow: hidden;
  pointer-events: none;
}

@media (max-width: 768px) {
  .carousel {
    height: 60vh;
  }
}

.carousel-item {
  --items: 10;
  --width: clamp(150px, 30vw, 300px);
  --height: clamp(200px, 40vw, 400px);
  --x: calc(var(--active) * 800%);
  --y: calc(var(--active) * 200%);
  --rot: calc(var(--active) * 120deg);

  overflow: hidden;
  position: absolute;
  z-index: var(--zIndex);
  width: var(--width);
  height: var(--height);
  margin: calc(var(--height) * -0.5) 0 0 calc(var(--width) * -0.5);
  border-radius: 10px;
  top: 50%;
  left: 50%;
  user-select: none;
  cursor: pointer;
  transform-origin: 0% 100%;
  box-shadow: 0 5px 50px 10px rgba(0, 0, 0, 0.2);
  background: black;
  pointer-events: all;
  transform: translate(var(--x), var(--y)) rotate(var(--rot));
  transition: transform 0.8s cubic-bezier(0, 0.02, 0, 1);

  img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    pointer-events: none;
  }
}

.carousel-box {
  position: absolute;
  z-index: 1;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  opacity: 1;

  &::before {
    content: '';
    position: absolute;
    z-index: 1;
    top: 0;
    left: 0;
    width: 100%;
    height: 100%;
    background: linear-gradient(
      to bottom,
      rgba(0, 0, 0, 0.45),
      rgba(0, 0, 0, 0) 25%,
      rgba(0, 0, 0, 0) 40%,
      rgba(0, 0, 0, 0.6) 65%,
      rgba(0, 0, 0, 0.92)
    );
  }
}

.title {
  position: absolute;
  z-index: 2;
  color: #fff;
  bottom: 20px;
  left: 20px;
  right: 20px;
  font-weight: 500;
  font-size: clamp(16px, 2.4vw, 26px);
  line-height: 1.2;
  overflow-wrap: anywhere;
  text-shadow: 0 2px 6px rgba(0, 0, 0, 0.6);
}

.title-text {
  display: -webkit-box;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 4;
  overflow: hidden;
}

.num {
  position: absolute;
  z-index: 1;
  color: #fff;
  font-weight: 500;
  top: 10px;
  left: 20px;
  font-size: clamp(20px, 10vw, 80px);
  text-shadow: 0 4px 4px rgba(0, 0, 0, 0.4);
}
</style>
