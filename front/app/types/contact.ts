// Must match ContactMessage::SUBJECTS in the API
export const contactSubjects = ['media_request', 'bug', 'suggestion', 'other'] as const;

export type ContactSubject = (typeof contactSubjects)[number];

export const contactSubjectLabels: Record<ContactSubject, string> = {
  media_request: "Demander l'ajout d'une œuvre",
  bug: 'Signaler un problème',
  suggestion: 'Proposer une amélioration',
  other: 'Autre demande'
};

export const isContactSubject = (value: unknown): value is ContactSubject =>
  contactSubjects.includes(value as ContactSubject);
