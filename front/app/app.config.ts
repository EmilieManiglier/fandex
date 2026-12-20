export default defineAppConfig({
  ui: {
    icons: {
      // Global loading icon for all components that support it
      loading: 'mingcute:loading-3-fill'
    },
    calendar: {
      slots: {
        cellTrigger: 'data-disabled:pointer-events-none'
      }
    },
    modal: {
      slots: {
        header: 'items-start gap-3',
        wrapper: 'min-w-0',
        close: 'static -my-1 ms-auto shrink-0'
      }
    },
    avatar: {
      slots: {
        root: 'bg-primary-strong! border-2 border-primary-300 min-w-12 min-h-12 uppercase',
        fallback: 'bg-primary-strong! text-white! uppercase'
      }
    },
    badge: {
      slots: {
        base: 'rounded-full! border font-bold px-2! text-[0.7rem]!'
      },
      compoundVariants: [
        {
          color: 'primary',
          variant: 'solid',
          class: 'text-primary-400 border-primary-400 bg-primary-800'
        },
        {
          color: 'secondary',
          variant: 'solid',
          class: 'text-secondary-400 border-secondary-400 bg-secondary-800!'
        },
        {
          color: 'warning',
          variant: 'solid',
          class: 'text-warning border-warning bg-warning-hover'
        },
        {
          color: 'error',
          variant: 'solid',
          class: 'text-error-light border-error-light bg-error/10'
        },
        {
          color: 'neutral',
          variant: 'solid',
          class: 'bg-surface-light text-gray-100 border-border'
        }
      ],
      variants: {
        color: {
          purple: 'text-purple border-purple bg-purple-hover',
          pink: 'text-pink border-pink bg-pink-hover'
        }
      }
    },
    breadcrumb: {
      slots: {
        root: 'bg-surface-light/90 rounded-full border border-border p-3 w-fit max-w-[calc(100vw-2rem)]',
        linkLabel: 'text-xs md:text-sm',
        list: 'flex-wrap'
      }
    },
    button: {
      slots: {
        base: 'rounded-lg w-fit flex items-center justify-center'
      },
      compoundVariants: [
        {
          color: 'primary',
          variant: 'solid',
          class:
            'p-3 text-white bg-primary-strong hover:bg-primary-strong-hover active:bg-primary-strong-hover disabled:bg-primary-600 focus-visible:outline-dashed focus-visible:outline-1 focus-visible:outline-gray-200 focus-visible:outline-offset-2'
        },
        {
          color: 'primary',
          variant: 'outline',
          class:
            'p-3 text-primary bg-surface-light hover:bg-surface focus-visible:outline-dashed focus-visible:outline-1 focus-visible:outline-gray-200 focus-visible:outline-offset-2'
        },
        {
          color: 'secondary',
          variant: 'solid',
          class:
            'p-3 text-ink disabled:bg-secondary-600 focus-visible:outline-dashed focus-visible:outline-1 focus-visible:outline-gray-200 focus-visible:outline-offset-2'
        },
        {
          color: 'error',
          variant: 'solid',
          class:
            'p-3 text-white bg-error-strong hover:bg-error-strong-hover active:bg-error-strong-hover focus-visible:outline-dashed focus-visible:outline-1 focus-visible:outline-gray-200 focus-visible:outline-offset-2'
        },
        {
          color: 'error',
          variant: 'outline',
          class:
            'p-3 text-error border-error hover:bg-error/10 focus-visible:outline-dashed focus-visible:outline-1 focus-visible:outline-gray-200 focus-visible:outline-offset-2'
        },
        {
          color: 'neutral',
          variant: 'solid',
          class:
            'p-3 text-gray-100 bg-surface-elevated border-border border hover:bg-gray-500 disabled:bg-gray-700 focus-visible:outline-dashed focus-visible:outline-1 focus-visible:outline-gray-200 focus-visible:outline-offset-2'
        },
        {
          color: 'neutral',
          variant: 'ghost',
          class:
            'p-3 text-gray-100 bg-transparent hover:bg-gray-500 disabled:text-gray-300 focus-visible:outline-dashed focus-visible:outline-1 focus-visible:outline-gray-200 focus-visible:outline-offset-2'
        }
      ]
    },
    dropdownMenu: {
      slots: {
        content: 'dropdown-menu-content',
        separator: 'dropdown-separator'
      }
    },
    formField: {
      slots: {
        label: 'text-gray-300 font-bold text-sm',
        error: 'text-xs text-error',
        help: 'text-xs text-gray-300',
        hint: 'text-xs'
      }
    },
    input: {
      slots: {
        base: 'rounded-lg bg-surface-light! text-gray-300 p-3! ring-border-strong! focus-visible:ring-primary!'
      }
    },
    switch: {
      slots: {
        base: 'data-[state=unchecked]:bg-border-strong'
      }
    },
    selectMenu: {
      slots: {
        base: 'rounded-lg! p-3! bg-surface-light! w-full ring-border-strong! focus-visible:ring-primary!',
        input: 'focus-visible:ring-0! ring-0! bg-surface-light!',
        viewport: 'bg-surface-light',
        item: 'hover:bg-primary-700/50 hover:font-bold hover:text-primary-300'
      }
    },
    select: {
      slots: {
        base: 'rounded-lg! p-3! bg-surface-light! w-full ring-border-strong! focus-visible:ring-primary!',
        viewport: 'bg-surface-light',
        item: 'hover:bg-primary-700/50 hover:font-bold hover:text-primary-300'
      }
    }
  }
});
