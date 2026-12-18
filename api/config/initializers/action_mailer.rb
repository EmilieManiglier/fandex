# frozen_string_literal: true

# Mails are enqueued once the transaction is committed: the job reads the record from the database,
# and a mail sent from a callback (e.g. Devise email change) must see the committed changes
Rails.application.config.after_initialize do
  ActionMailer::MailDeliveryJob.enqueue_after_transaction_commit = true
end
