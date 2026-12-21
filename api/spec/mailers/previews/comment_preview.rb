# frozen_string_literal: true

# Preview all comment emails at http://localhost:3000/rails/mailers/comment
class CommentPreview < ActionMailer::Preview
  def moderated_email
    CommentMailer.with(
      email: User.first.email,
      username: User.first.username,
      work_title: 'Dune',
      work_slug: 'dune',
      content: "Quel film !\nÀ la fin, Paul devient empereur.",
      reason: 'spoiler',
      comment: 'Pensez à utiliser le bouton spoiler pour masquer la fin.'
    ).moderated
  end
end
