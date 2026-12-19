class InvitesController < ApplicationController
  before_action :authenticate_user!
  before_action :protect_invitation_page

  def index
    authorize! :index, Invite
    @invite = Invite.new
    load_invites
  end

  def create
    authorize! :create, Invite
    @invite, token = Invite.issue(inviter: current_user, email: params.expect(invite: [ :email ])[:email])
    load_invites
    return render :index, status: :unprocessable_content unless @invite.persisted?

    @invitation_url = accept_invite_url(**Rails.configuration.action_mailer.default_url_options, token: token)
    deliver_invitation
    @invite = Invite.new
    render :index, status: :created
  end

  def destroy
    invite = visible_invites.find(params.expect(:id))
    authorize! :revoke, invite

    if invite.revoke
      redirect_to invites_path, notice: "Приглашение отозвано", status: :see_other
    else
      redirect_to invites_path, alert: "Отозвать можно только действующее приглашение", status: :see_other
    end
  end

  private

  def load_invites
    @invites = visible_invites.includes(inviter: :profile, invitee: :profile).order(created_at: :desc, id: :desc)
  end

  def visible_invites
    return Invite.all if current_user.is_admin?

    Invite.where(inviter: current_user)
  end

  def deliver_invitation
    InviteMailer.with(invite: @invite, invitation_url: @invitation_url).invitation.deliver_now
    flash.now[:notice] = "Приглашение создано и передано почтовому сервису"
  rescue Net::SMTPError, IOError, SocketError, SystemCallError, Timeout::Error
    flash.now[:alert] = "Письмо отправить не удалось. Скопируйте ссылку и передайте её получателю."
  end

  def protect_invitation_page
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "strict-origin"
  end
end
