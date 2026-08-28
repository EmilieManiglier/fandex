import DOMPurify from 'isomorphic-dompurify';

const defaultSanitizeOptions = {
  ALLOWED_TAGS: [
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
  ],
  ALLOWED_ATTR: ['href', 'target', 'rel', 'style']
};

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

function sanitizeStyle(style: string): string {
  return style
    .split(';')
    .map((declaration) => declaration.trim())
    .filter((declaration) => {
      if (!declaration) return false;
      const [property] = declaration.split(':');
      if (!property) return false;
      const cleanProperty = property.trim().toLowerCase();
      return ALLOWED_CSS_PROPERTIES.includes(cleanProperty);
    })
    .join('; ');
}

type SanitizeHtmlOptions = Parameters<typeof DOMPurify.sanitize>[1];

let styleHookInstalled = false;

function ensureStyleHook() {
  if (styleHookInstalled) return;
  DOMPurify.addHook('uponSanitizeAttribute', (_node, data) => {
    if (data.attrName === 'style') {
      data.attrValue = sanitizeStyle(data.attrValue);
    }
  });
  styleHookInstalled = true;
}

export function sanitizeHtml(html: string, options?: SanitizeHtmlOptions): string {
  if (!html) return '';
  ensureStyleHook();
  return DOMPurify.sanitize(html, {
    ...defaultSanitizeOptions,
    ...options
  });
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
