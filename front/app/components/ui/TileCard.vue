<script setup lang="ts">
type Feature = { icon: string; title: string; description: string; items?: string[] };

defineProps<{ feature: Feature }>();
</script>

<template>
  <div class="feature-card">
    <span class="icon">
      <UIcon :name="feature.icon" />
    </span>
    <h3 class="title-sm my-4">{{ feature.title }}</h3>
    <p class="text-sm">{{ feature.description }}</p>
    <ul v-if="feature.items?.length" class="mt-4 flex flex-col gap-2 text-sm">
      <li v-for="item in feature.items" :key="item" class="flex items-center gap-2">
        <UIcon name="lucide:check" class="text-secondary size-4 shrink-0" aria-hidden="true" />
        {{ item }}
      </li>
    </ul>
    <div class="shine"></div>
    <div class="background">
      <div class="line line-1"></div>
      <div class="line line-2"></div>
      <div class="line line-3"></div>
    </div>
  </div>
</template>

<style scoped>
.feature-card {
  /* Overlays derived from the theme text color so the card adapts to dark and light themes */
  --card-background-color: color-mix(in srgb, var(--color-gray-100) 1.5%, transparent);
  --card-border-color: color-mix(in srgb, var(--color-gray-100) 10%, transparent);
  --card-icon-background-color: color-mix(in srgb, var(--color-gray-100) 8%, transparent);
  --card-icon-border-color: color-mix(in srgb, var(--color-gray-100) 12%, transparent);
  --card-line-color: var(--color-border);
  --card-hover-icon-background-color: rgba(33, 150, 243, 0.1);
  --card-hover-icon-border-color: rgba(33, 150, 243, 0.2);

  background-color: var(--color-surface-light);
  box-shadow:
    0px 3px 6px rgba(0, 0, 0, 0.05),
    0px 8px 15px rgba(0, 0, 0, 0.1),
    0 0 0 1px var(--card-border-color);
  padding: 56px 16px 16px 16px;
  border-radius: 0.94rem;
  position: relative;

  &::before {
    content: '';
    position: absolute;
    inset: 0;
    border-radius: 0.94rem;
    background-color: var(--card-background-color);
  }

  .icon {
    padding: 0.5rem;
    width: 2.5rem;
    height: 2.5rem;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 50%;
    background-color: var(--card-icon-background-color);
    border: 1px solid var(--card-icon-border-color);
    backdrop-filter: blur(2px);
    transition:
      background-color 0.25s,
      border-color 0.25s;
  }

  .shine {
    border-radius: inherit;
    position: absolute;
    inset: 0;
    z-index: 1;
    overflow: hidden;
    opacity: 0;
    transition: opacity 0.5s;

    &::before {
      content: '';
      width: 150%;
      padding-bottom: 150%;
      border-radius: 50%;
      position: absolute;
      left: 50%;
      bottom: 55%;
      filter: blur(35px);
      opacity: 0.4;
      transform: translateX(-50%);
      background-image: conic-gradient(
        from 205deg at 50% 50%,
        rgba(33, 150, 243, 0) 0deg,
        #14b8a6 25deg,
        rgba(33, 150, 243, 0.18) 295deg,
        rgba(33, 150, 243, 0) 360deg
      );
    }
  }

  .background {
    position: absolute;
    inset: 0;
    overflow: hidden;
    -webkit-mask-image: radial-gradient(circle at 60% 5%, black 0%, black 15%, transparent 60%);
    mask-image: radial-gradient(circle at 60% 5%, black 0%, black 15%, transparent 60%);

    .line {
      position: absolute;
      inset: 0;
      opacity: 0;
      transition: opacity 0.35s;

      &::before,
      &::after {
        content: '';
        position: absolute;
        background-color: var(--card-line-color);
        transition: transform 0.35s;
      }

      &::before {
        left: 0;
        right: 0;
        height: 1px;
        transform-origin: 0 50%;
        transform: scaleX(0);
      }

      &::after {
        top: 0;
        bottom: 0;
        width: 1px;
        transform-origin: 50% 0;
        transform: scaleY(0);
      }

      &.line-1 {
        &:before {
          top: 10%;
        }

        &::after {
          left: 22.5%;
        }

        &::before,
        &::after {
          transition-delay: 0.3s;
        }
      }

      &.line-2 {
        &::before {
          top: 32.5%;
        }

        &::after {
          left: 50%;
        }

        &::before,
        &::after {
          transition-delay: 0.15s;
        }
      }

      &.line-3 {
        &::before {
          top: 55%;
        }

        &::after {
          right: 22.5%;
        }
      }
    }
  }

  &:hover {
    .icon {
      background-color: var(--card-hover-icon-background-color);
      border-color: var(--card-hover-icon-border-color);
      color: var(--text-color-secondary);
    }

    .shine {
      opacity: 1;
      transition-duration: 0.5s;
      transition-delay: 0s;
    }

    .background {
      .line {
        opacity: 1;
        transition-duration: 0.15s;

        &:before {
          transform: scaleX(1);
        }

        &::after {
          transform: scaleY(1);
        }

        &.line-1 {
          &::before,
          &::after {
            transition-delay: 0s;
          }
        }

        &.line-2 {
          &::before,
          &::after {
            transition-delay: 0.15s;
          }
        }

        &.line-3 {
          &::before,
          &::after {
            transition-delay: 0.3s;
          }
        }
      }
    }
  }
}
</style>
