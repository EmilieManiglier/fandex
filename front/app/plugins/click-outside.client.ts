type TargetElement = HTMLElement & {
  clickOutsideEvent: (event: MouseEvent) => void;
};

export default defineNuxtPlugin((nuxtApp) => {
  nuxtApp.vueApp.directive('click-outside', {
    beforeMount(el: TargetElement, binding: { value: (event: MouseEvent) => void }) {
      el.clickOutsideEvent = function (event: MouseEvent) {
        // Check if the clicked element is neither the element
        // to which the directive is applied nor its child
        if (!(el === event.target || el.contains(event.target as Node))) {
          binding.value(event);
        }
      };
      document.addEventListener('click', el.clickOutsideEvent);
    },
    unmounted(el: TargetElement) {
      document.removeEventListener('click', el.clickOutsideEvent);
    }
  });
});
