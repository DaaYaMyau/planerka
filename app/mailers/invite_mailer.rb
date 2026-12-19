class InviteMailer < ApplicationMailer
  def invitation
    @invite = params.fetch(:invite)
    @invitation_url = params.fetch(:invitation_url)

    mail to: @invite.email, from: ENV.fetch("PLANERKA_MAIL_FROM", "Планёрка <noreply@planerka.example>"),
         subject: "Вас пригласили на Планёрку"
  end
end
