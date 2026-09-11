<script lang="ts">
export type CarouselItem = {
  title: string;
  image: string;
  releaseDate: string;
};
</script>

<script setup lang="ts">
const props = defineProps<{ items: CarouselItem[] }>();
const { $viewport } = useNuxtApp();

const SPEED_DRAG = -0.1;

const progress = ref($viewport.isLessThan('tablet') ? 10 : 20);
const startX = ref(0);
const isDown = ref(false);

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
  startX.value = e instanceof MouseEvent ? e.clientX : (e.touches?.[0]?.clientX ?? 0);
};

const handleMouseMove = (e: MouseEvent | TouchEvent) => {
  if (!isDown.value) return;

  const x = e instanceof MouseEvent ? e.clientX : (e.touches?.[0]?.clientX ?? 0);

  progress.value += (x - startX.value) * SPEED_DRAG;
  startX.value = x;
  clampProgress();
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
        <div class="title">
          <NuxtTime :datetime="item.releaseDate" year="numeric" class="block text-xs" />
          {{ item.title }}
        </div>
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
      rgba(0, 0, 0, 0.3),
      rgba(0, 0, 0, 0) 30%,
      rgba(0, 0, 0, 0) 50%,
      rgba(0, 0, 0, 0.5)
    );
  }
}

.title {
  position: absolute;
  z-index: 1;
  color: #fff;
  bottom: 20px;
  left: 20px;
  width: 100%;
  font-weight: 500;
  font-size: clamp(20px, 3vw, 30px);
  text-shadow: 0 2px 2px rgba(0, 0, 0, 0.2);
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
