class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :teaser_gate, if: -> { Rails.configuration.x.teaser }
  helper_method :media_service_available?

  rescue_from CanCan::AccessDenied do
    if user_signed_in?
      redirect_to root_path, alert: "У вас нет доступа к этой странице"
    else
      redirect_to new_user_session_path, alert: "Войдите, чтобы продолжить"
    end
  end

  private

  def teaser_gate
    return if media_service_available?
    return if controller_path.in?(%w[ home pages subscriptions invites invite_acceptances ])
    return if devise_controller? && controller_name == "sessions"

    redirect_to root_path
  end

  def media_service_available?
    return true unless Rails.configuration.x.teaser
    return false unless user_signed_in?
    return true if current_user.is_admin?
    return @invited_member if instance_variable_defined?(:@invited_member)

    @invited_member = Invite.where.not(accepted_at: nil).exists?(invitee_id: current_user.id)
  end
end
