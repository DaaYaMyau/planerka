class InviteAcceptancesController < ApplicationController
  before_action :load_invitation

  def show
    @user = User.new
  end

  def create
    return render :show, status: :conflict if user_signed_in?

    @user = User.new(params.expect(user: [ :password, :password_confirmation ]))
    if @invite.accept(@user)
      sign_in(:user, @user)
      redirect_to profile_path, notice: "Аккаунт создан. Добро пожаловать на Планёрку!", status: :see_other
    else
      @invite.reload
      render :show, status: @invite.status == :active ? :unprocessable_content : :gone
    end
  end

  private

  def load_invitation
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "no-referrer"
    @token = params[:token]
    @invite = Invite.find_by_token(@token)
    return if @invite&.status == :active

    render :show, status: @invite ? :gone : :not_found
  end
end
