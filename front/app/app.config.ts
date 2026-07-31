export default defineAppConfig({
  ui: {
    icons: {
      // Global loading icon for all components that support it
      loading: 'mingcute:loading-3-fill'
    },
    avatar: {
      slots: {
        root: 'app-avatar',
        fallback: 'app-avatar'
      }
    },
    button: {
      slots: {
        base: 'rounded-full w-fit'
      },
      compoundVariants: [
        {
          color: 'primary',
          variant: 'solid',
          class:
            'px-4 py-2 h-fit gap-2 bg-primary text-white hover:bg-primary-dark focus-visible:ring-2 focus-visible:ring-primary-light'
        },
        {
          color: 'primary',
          variant: 'outline',
          class:
            'px-4 py-2 h-fit gap-2 border border-primary bg-[var(--color-background)] text-primary hover:bg-[var(--color-background)/20] focus-visible:ring-2 focus-visible:ring-primary-light'
        }
      ]
    },
    dropdownMenu: {
      slots: {
        content: 'dropdown-menu-content',
        separator: 'dropdown-separator'
      }
    },
    input: {
      slots: {
        base: 'app-input'
      }
    },
    selectMenu: {
      slots: {
        base: 'select-menu',
        placeholder: 'select-menu-placeholder',
        input: 'select-menu-input',
        leadingIcon: 'select-menu-leading-icon',
        trailingClear: 'select-menu-trailing-clear'
      }
    },
    select: {
      slots: {
        base: 'select-menu',
        placeholder: 'select-menu-placeholder',
        input: 'select-menu-input',
        leadingIcon: 'select-menu-leading-icon',
        trailing: 'select-trailing'
      }
    }
  }
});
