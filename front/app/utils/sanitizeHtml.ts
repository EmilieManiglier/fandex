import { FilterXSS } from 'xss';

const ALLOWED_TAGS = [
  'p',
  'br',
  'strong',
  'em',
  'ul',
  'ol',
  'li',
  'a',
  'span',
  'table',
  'thead',
  'tbody',
  'tr',
  'th',
  'td',
  'hr',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'blockquote'
];

const ALLOWED_ATTRIBUTES = ['href', 'target', 'rel', 'style'];

const ALLOWED_CSS_PROPERTIES = [
  'color',
  'background-color',
  'font-size',
  'font-weight',
  'font-style',
  'font-family',
  'text-align',
  'text-decoration',
  'text-transform',
  'line-height',
  'letter-spacing',
  'word-spacing',
  'display',
  'vertical-align',
  'opacity',
  'list-style',
  'list-style-type'
];

const sanitizer = new FilterXSS({
  allowList: Object.fromEntries(ALLOWED_TAGS.map((tag) => [tag, ALLOWED_ATTRIBUTES])),
  css: {
    whiteList: Object.fromEntries(ALLOWED_CSS_PROPERTIES.map((property) => [property, true]))
  },
  // Drop disallowed tags but keep their text, except for tags whose content is code
  stripIgnoreTag: true,
  stripIgnoreTagBody: ['script', 'style']
});

export function sanitizeHtml(html: string): string {
  if (!html) return '';
  return sanitizer.process(html);
}

export function sanitizeTextContent(html?: string | null): string {
  return sanitizeHtml(html ?? '')
    .replace(/<[^>]*>/g, ' ')
    .trim();
}

export function sanitizeHeadingContent(html?: string | null): string {
  return sanitizeHtml(html ?? '')
    .replace(/<p>/g, '<span class="title-block">')
    .replace(/<\/p>/g, '</span>');
}
