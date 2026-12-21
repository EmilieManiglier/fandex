import { Mark, mergeAttributes } from '@tiptap/core';
import type { EditorCustomHandlers } from '@nuxt/ui';

export const SPOILER_MARK = 'spoiler';

// A passage of a comment hidden until the reader chooses to reveal it.
// Stored as <span data-spoiler>, the only attribute kept for it by sanitizeHtml.
export const SpoilerMark = Mark.create({
  name: SPOILER_MARK,
  // Typing right after a spoiler does not extend it
  inclusive: false,

  parseHTML() {
    return [{ tag: 'span[data-spoiler]' }];
  },

  renderHTML({ HTMLAttributes }) {
    return ['span', mergeAttributes(HTMLAttributes, { 'data-spoiler': '' }), 0];
  }
});

// Toolbar handler of UEditor, whose built-in "mark" item only accepts its own marks
export const spoilerEditorHandlers = {
  spoiler: {
    canExecute: (editor) => editor.can().toggleMark(SPOILER_MARK),
    execute: (editor) => editor.chain().focus().toggleMark(SPOILER_MARK),
    isActive: (editor) => editor.isActive(SPOILER_MARK),
    // A spoiler wraps a selected passage: an empty selection outside of a spoiler has nothing to hide
    isDisabled: (editor) => editor.state.selection.empty && !editor.isActive(SPOILER_MARK)
  }
} satisfies EditorCustomHandlers;
