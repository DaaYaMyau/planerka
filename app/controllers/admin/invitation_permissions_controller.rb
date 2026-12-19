module Admin
  class InvitationPermissionsController < BaseController
    def update
      email = params.expect(:email).strip.downcase
      permission = params.expect(:allowed)
      user = User.find_by(email: email, is_admin: false)

      if user && permission.in?(%w[ 0 1 ])
        user.update!(can_issue_invites: permission == "1")
        notice = permission == "1" ? "Пользователь теперь может выдавать приглашения" : "Право выдавать приглашения снято"
        redirect_to invites_path, notice: notice, status: :see_other
      else
        redirect_to invites_path, alert: "Укажите почту обычного пользователя и выберите действие", status: :see_other
      end
    end
  end
end
