require "test_helper"

class InvitationsWorkflowTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "формы выдачи и принятия работают с включённой проверкой CSRF" do
    controllers = [ InvitesController, InviteAcceptancesController ]
    protection_settings = controllers.to_h { |controller| [ controller, controller.allow_forgery_protection ] }
    controllers.each { |controller| controller.allow_forgery_protection = true }
    https!
    headers = { "Origin" => "https://www.example.com" }
    admin = users(:admin)
    email = "invite-with-csrf@example.test"
    password = SecureRandom.hex(16)

    sign_in admin
    get invites_path
    assert_equal "strict-origin", response.headers["Referrer-Policy"]
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_select "form[action=?] input[name=authenticity_token]", invites_path do |fields|
      post invites_path, params: { authenticity_token: fields.first["value"], invite: { email: email } }, headers: headers
    end
    assert_response :created
    invitation_path = URI.parse(css_select("input#invitation_url").first["value"]).request_uri
    sign_out admin

    get invitation_path
    assert_equal "strict-origin", response.headers["Referrer-Policy"]
    assert_equal "no-store", response.headers["Cache-Control"]
    authenticity_token = css_select("form[action='/accept-invite'] input[name=authenticity_token]").first["value"]
    token = css_select("form[action='/accept-invite'] input[name=token]").first["value"]
    post accept_invite_path, params: {
      authenticity_token: authenticity_token, token: token, user: { password: password, password_confirmation: password }
    }, headers: headers
    assert_redirected_to root_path
    assert_equal :accepted, Invite.find_by!(email: email).status
  ensure
    protection_settings&.each { |controller, setting| controller.allow_forgery_protection = setting }
  end

  test "администратор приглашает по почте, гость регистрируется и голосует, ссылку повторить нельзя" do
    admin = users(:admin)
    email = "invite-recipient@example.test"
    password = SecureRandom.hex(16)
    sign_in admin
    get profile_path
    assert_select "a[href=?]", invites_path, text: "Приглашения"
    get invites_path
    assert_select "form[action=?] input[name='invite[email]']", invites_path

    assert_emails 1 do
      post invites_path, params: { invite: { email: "  #{email.upcase}  " } }
    end
    assert_response :created
    link = css_select("input#invitation_url").first["value"]
    assert_equal [ email ], ActionMailer::Base.deliveries.last.to
    assert ActionMailer::Base.deliveries.last.body.decoded.include?(link), "В письме должна быть ссылка из формы выдачи"
    invite = Invite.find_by!(email: email)
    assert_equal admin, invite.inviter
    token = Rack::Utils.parse_query(URI.parse(link).query).fetch("token")
    assert invite.token_digest == Digest::SHA256.hexdigest(token), "В базе должен храниться хеш, а не токен"
    sign_out admin

    recipient_path = URI.parse(link).request_uri
    get recipient_path
    assert_response :success
    assert_select "input#invited_email[readonly][value=?]", email
    assert_equal "no-store", response.headers["Cache-Control"]

    assert_no_difference "User.count" do
      post accept_invite_path, params: { token: token, user: { password: "x", password_confirmation: "y" } }
    end
    assert_response :unprocessable_content
    assert_equal :active, invite.reload.status

    assert_difference [ "User.count", "Profile.count" ], 1 do
      post accept_invite_path, params: { token: token, user: {
        email: "substitute@example.test", password: password, password_confirmation: password,
        is_admin: "1", can_issue_invites: "1"
      } }
    end
    assert_redirected_to root_path
    account = invite.reload.invitee
    assert_equal :accepted, invite.status
    assert_equal email, account.email
    assert account.profile.present?
    assert_not account.is_admin?
    assert_not account.can_issue_invites?

    story = stories(:published)
    get story_path(story)
    assert_select "form[action=?]", story_votes_path(story), minimum: 1
    assert_difference "Vote.count", 1 do
      post story_votes_path(story), params: { verdict: "normal" }
    end
    assert_equal "normal", story.votes.find_by!(user: account).verdict

    sign_out account
    get recipient_path
    assert_response :gone
    assert_includes response.body, "уже использовано"
    assert_no_difference "User.count" do
      post accept_invite_path, params: { token: token, user: { password: password, password_confirmation: password } }
    end
    assert_response :gone

    sign_in admin
    get invites_path
    assert_select "tbody tr", text: /Принято/
    assert_select "input#invitation_url", count: 0
  end

  test "только администратор выдаёт право, приглашение принадлежит обычному пригласившему" do
    admin = users(:admin)
    sender = users(:anna)
    email = "second-recipient@example.test"
    sign_in sender
    assert_no_difference "Invite.count" do
      post invites_path, params: { invite: { email: email } }
    end
    assert_redirected_to root_path
    patch admin_invitation_permission_path, params: { email: sender.email, allowed: "1" }
    assert_redirected_to root_path
    assert_not sender.reload.can_issue_invites?

    sign_in admin
    get invites_path
    assert_select "form[action=?] button[name='allowed'][value='1']", admin_invitation_permission_path
    patch admin_invitation_permission_path, params: { email: sender.email, allowed: "1" }
    assert_redirected_to invites_path
    assert sender.reload.can_issue_invites?

    admin_invite, = Invite.issue(inviter: admin, email: "admin-recipient@example.test")
    sign_in sender
    get invites_path
    assert_not_includes response.body, admin_invite.email
    assert_emails 1 do
      post invites_path, params: { invite: { email: email, inviter_id: admin.id } }
    end
    assert_response :created
    assert_equal sender, Invite.find_by!(email: email).inviter
    delete invite_path(admin_invite)
    assert_response :not_found
    assert_equal :active, admin_invite.reload.status

    sign_in admin
    patch admin_invitation_permission_path, params: { email: sender.email, allowed: "0" }
    assert_not sender.reload.can_issue_invites?
    sign_in sender
    post invites_path, params: { invite: { email: "after-permission@example.test" } }
    assert_redirected_to root_path
  end

  test "истёкшее, отозванное и неизвестное приглашение дают понятный отказ" do
    admin = users(:admin)
    expired, expired_token = Invite.issue(inviter: admin, email: "expired@example.test")
    expired.update!(expires_at: 1.minute.ago)
    revoked, revoked_token = Invite.issue(inviter: admin, email: "revoked@example.test")
    sign_in admin
    delete invite_path(revoked)
    assert_redirected_to invites_path
    assert_equal :revoked, revoked.reload.status
    sign_out admin

    get accept_invite_path(token: expired_token)
    assert_response :gone
    assert_includes response.body, "Срок действия приглашения истёк"
    get accept_invite_path(token: revoked_token)
    assert_response :gone
    assert_includes response.body, "Приглашение отозвано"
    get accept_invite_path(token: "unknown")
    assert_response :not_found
    assert_includes response.body, "Приглашение не найдено"
  end

  test "свободная регистрация закрыта, существующий вход и восстановление работают" do
    assert_no_difference "User.count" do
      get "/users/sign_up"
      assert_response :not_found
      post "/users", params: { user: { email: "without-invite@example.test", password: SecureRandom.hex(16) } }
      assert_response :not_found
    end

    user = users(:anna)
    get new_user_session_path
    assert_response :success
    assert_select "a[href=?]", new_user_password_path, minimum: 1
    assert_emails 1 do
      post user_password_path, params: { user: { email: user.email } }
    end
    assert_redirected_to new_user_session_path
    replacement = SecureRandom.hex(16)
    reset_link = Nokogiri::HTML(ActionMailer::Base.deliveries.last.body.decoded).at_css("a")["href"]
    reset_token = Rack::Utils.parse_query(URI.parse(reset_link).query).fetch("reset_password_token")
    patch user_password_path, params: { user: {
      reset_password_token: reset_token, password: replacement, password_confirmation: replacement
    } }
    assert_redirected_to root_path
    delete destroy_user_session_path
    post user_session_path, params: { user: { email: user.email, password: replacement } }
    assert_redirected_to root_path
    get edit_user_registration_path
    assert_response :success
  end

  test "публичные страницы и карточки доступны без аккаунта" do
    [ root_path, about_path, articles_path, companies_path ].each do |path|
      get path
      assert_response :success
    end
    get api_v1_reflection_cards_path, params: { ids: [ stories(:pending).id, stories(:published).id ].join(",") }
    assert_response :success
    cards = JSON.parse(response.body).fetch("cards")
    assert_equal [ stories(:published).id ], cards.pluck("id")
    assert cards.first.fetch("title").present?
  end
end
